// isla-sandbox-input: a virtual pointer and a virtual keyboard that stay
// plugged into a Wayland compositor, driven by one command per stdin line.
// A headless compositor has no input devices, so its seat has no pointer
// or keyboard capability and clients never get hover or key focus; a
// device that lives only as long as one wlrctl call drops the capability
// again right after. Each command answers "ok" or "error: ..." on stdout.
//
//   motion X Y W H     pointer to X,Y in a W x H layout (absolute)
//   button BTN press|release
//   click [BTN]        BTN: left (default), right, middle, back, forward
//   scroll DY          DY wheel steps, positive is down
//   key COMBO          e.g. Return, Escape, ctrl+a, super (a tap)
//   type TEXT          ASCII text on a US keymap
//   keydown KEY        press KEY and keep it down (the client repeats it),
//   keyup KEY          until keyup lets it go; a modifier's state is not set
//   hold [MODS]        keep modifiers down (ctrl, ctrl+shift, ralt for the
//                      right Alt) for the keys, clicks and drags that follow;
//                      none (default) lets go
//   drag HZ W H X1 Y1 X2 Y2 ...
//                      left button down at the first point, to each next
//                      point at HZ motion events a second, up at the last
#define _GNU_SOURCE
#include <linux/input-event-codes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>
#include <wayland-client.h>
#include <xkbcommon/xkbcommon.h>

#include "virtual-keyboard-unstable-v1.h"
#include "wlr-virtual-pointer-unstable-v1.h"

static struct wl_seat *seat;
static struct zwlr_virtual_pointer_manager_v1 *pointer_manager;
static struct zwp_virtual_keyboard_manager_v1 *keyboard_manager;
static struct zwlr_virtual_pointer_v1 *pointer;
static struct zwp_virtual_keyboard_v1 *keyboard;
static struct xkb_keymap *keymap;

static void global(void *data, struct wl_registry *registry, uint32_t name, const char *interface,
                   uint32_t version) {
    (void)data;
    (void)version;
    if (!seat && strcmp(interface, wl_seat_interface.name) == 0)
        seat = wl_registry_bind(registry, name, &wl_seat_interface, 1);
    else if (strcmp(interface, zwlr_virtual_pointer_manager_v1_interface.name) == 0)
        pointer_manager = wl_registry_bind(registry, name, &zwlr_virtual_pointer_manager_v1_interface, 1);
    else if (strcmp(interface, zwp_virtual_keyboard_manager_v1_interface.name) == 0)
        keyboard_manager = wl_registry_bind(registry, name, &zwp_virtual_keyboard_manager_v1_interface, 1);
}

static void global_remove(void *data, struct wl_registry *registry, uint32_t name) {
    (void)data;
    (void)registry;
    (void)name;
}

static const struct wl_registry_listener registry_listener = {global, global_remove};

static uint32_t now_ms(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint32_t)(ts.tv_sec * 1000 + ts.tv_nsec / 1000000);
}

static int upload_keymap(void) {
    struct xkb_context *context = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    struct xkb_rule_names names = {.layout = "us"};
    keymap = context ? xkb_keymap_new_from_names(context, &names, XKB_KEYMAP_COMPILE_NO_FLAGS) : NULL;
    if (!keymap)
        return -1;
    char *text = xkb_keymap_get_as_string(keymap, XKB_KEYMAP_FORMAT_TEXT_V1);
    size_t size = strlen(text) + 1;
    int fd = memfd_create("isla-sandbox-keymap", MFD_CLOEXEC);
    if (fd < 0 || write(fd, text, size) != (ssize_t)size)
        return -1;
    zwp_virtual_keyboard_v1_keymap(keyboard, WL_KEYBOARD_KEYMAP_FORMAT_XKB_V1, fd, size);
    close(fd);
    free(text);
    return 0;
}

static uint32_t mod_mask(const char *name) {
    xkb_mod_index_t index = xkb_keymap_mod_get_index(keymap, name);
    return index == XKB_MOD_INVALID ? 0 : 1u << index;
}

// The evdev code and shift level that type `sym` on the US keymap.
static int find_key(xkb_keysym_t sym, uint32_t *code, int *shifted) {
    for (xkb_keycode_t kc = xkb_keymap_min_keycode(keymap); kc <= xkb_keymap_max_keycode(keymap); kc++) {
        for (int level = 0; level < 2; level++) {
            const xkb_keysym_t *syms;
            int n = xkb_keymap_key_get_syms_by_level(keymap, kc, 0, level, &syms);
            for (int i = 0; i < n; i++) {
                if (syms[i] == sym) {
                    *code = kc - 8;
                    *shifted = level;
                    return 0;
                }
            }
        }
    }
    return -1;
}

static void key_event(uint32_t code, int pressed) {
    zwp_virtual_keyboard_v1_key(keyboard, now_ms(), code,
                                pressed ? WL_KEYBOARD_KEY_STATE_PRESSED : WL_KEYBOARD_KEY_STATE_RELEASED);
}

static void set_mods(uint32_t mods) {
    zwp_virtual_keyboard_v1_modifiers(keyboard, mods, 0, 0, 0);
}

struct modifier {
    const char *name, *mod, *keysym;
};

static const struct modifier modifiers[] = {
    {"ctrl", XKB_MOD_NAME_CTRL, "Control_L"},
    {"alt", XKB_MOD_NAME_ALT, "Alt_L"},
    {"ralt", XKB_MOD_NAME_ALT, "Alt_R"},
    {"shift", XKB_MOD_NAME_SHIFT, "Shift_L"},
    {"super", XKB_MOD_NAME_LOGO, "Super_L"},
};

// Modifiers kept down by `hold`, under every later key and button.
static uint32_t held_mod_codes[4], held_mask;
static int held_mods;

static const struct modifier *modifier_named(const char *name) {
    for (size_t i = 0; i < sizeof modifiers / sizeof *modifiers; i++)
        if (strcmp(name, modifiers[i].name) == 0)
            return &modifiers[i];
    return NULL;
}

// Presses the held modifiers, taps the last key, releases in reverse.
static const char *press_combo(char *combo) {
    uint32_t held_codes[4], mods = held_mask;
    int held = 0;
    char *last = strrchr(combo, '+');
    char *key = last ? last + 1 : combo;
    if (last)
        *last = '\0';
    for (char *part = last ? strtok(combo, "+") : NULL; part; part = strtok(NULL, "+")) {
        const struct modifier *m = modifier_named(part);
        if (!m || held == 4)
            return "unknown modifier";
        int shifted;
        if (find_key(xkb_keysym_from_name(m->keysym, XKB_KEYSYM_NO_FLAGS), &held_codes[held], &shifted) < 0)
            return "modifier not in keymap";
        key_event(held_codes[held++], 1);
        mods |= mod_mask(m->mod);
        set_mods(mods);
    }
    const char *name = key;
    const struct modifier *alone = modifier_named(key);
    if (alone)
        name = alone->keysym;
    xkb_keysym_t sym = xkb_keysym_from_name(name, XKB_KEYSYM_NO_FLAGS);
    if (sym == XKB_KEY_NoSymbol)
        sym = xkb_keysym_from_name(name, XKB_KEYSYM_CASE_INSENSITIVE);
    uint32_t code;
    int shifted;
    if (sym == XKB_KEY_NoSymbol || find_key(sym, &code, &shifted) < 0)
        return "unknown key";
    key_event(code, 1);
    key_event(code, 0);
    while (held > 0)
        key_event(held_codes[--held], 0);
    set_mods(held_mask);
    return NULL;
}

// Lets go of the modifiers held before, then holds `mods` ("none" or
// e.g. "ctrl+shift") until the next hold.
static const char *hold_mods(char *mods) {
    while (held_mods > 0)
        key_event(held_mod_codes[--held_mods], 0);
    held_mask = 0;
    set_mods(0);
    if (!mods || !*mods || strcmp(mods, "none") == 0)
        return NULL;
    for (char *part = strtok(mods, "+"); part; part = strtok(NULL, "+")) {
        const struct modifier *m = modifier_named(part);
        int shifted;
        if (!m || held_mods == 4)
            return "unknown modifier";
        if (find_key(xkb_keysym_from_name(m->keysym, XKB_KEYSYM_NO_FLAGS), &held_mod_codes[held_mods], &shifted) < 0)
            return "modifier not in keymap";
        key_event(held_mod_codes[held_mods++], 1);
        held_mask |= mod_mask(m->mod);
        set_mods(held_mask);
    }
    return NULL;
}

// Presses (`down`) or releases one key, for a key held down: the client
// sees a press, then repeats it itself, until the release.
static const char *key_state(const char *name, int down) {
    if (!name || !*name)
        return "usage: keydown|keyup KEY";
    xkb_keysym_t sym = xkb_keysym_from_name(name, XKB_KEYSYM_NO_FLAGS);
    if (sym == XKB_KEY_NoSymbol)
        sym = xkb_keysym_from_name(name, XKB_KEYSYM_CASE_INSENSITIVE);
    uint32_t code;
    int shifted;
    if (sym == XKB_KEY_NoSymbol || find_key(sym, &code, &shifted) < 0)
        return "unknown key";
    key_event(code, down);
    return NULL;
}

static const char *type_text(const char *text) {
    uint32_t shift = mod_mask(XKB_MOD_NAME_SHIFT), shift_code;
    int shifted;
    if (find_key(XKB_KEY_Shift_L, &shift_code, &shifted) < 0)
        return "no shift key";
    for (const unsigned char *c = (const unsigned char *)text; *c; c++) {
        if (*c >= 0x80)
            return "only ASCII text";
        xkb_keysym_t sym = *c == '\n' ? XKB_KEY_Return : *c == '\t' ? XKB_KEY_Tab : xkb_utf32_to_keysym(*c);
        uint32_t code;
        if (find_key(sym, &code, &shifted) < 0)
            return "character not in keymap";
        if (shifted) {
            key_event(shift_code, 1);
            set_mods(shift);
        }
        key_event(code, 1);
        key_event(code, 0);
        if (shifted) {
            key_event(shift_code, 0);
            set_mods(0);
        }
    }
    return NULL;
}

static int button_code(const char *name, uint32_t *code) {
    if (!name || strcmp(name, "left") == 0)
        *code = BTN_LEFT;
    else if (strcmp(name, "right") == 0)
        *code = BTN_RIGHT;
    else if (strcmp(name, "middle") == 0)
        *code = BTN_MIDDLE;
    // The side buttons, which Qt reports as BackButton and ForwardButton.
    else if (strcmp(name, "back") == 0)
        *code = BTN_SIDE;
    else if (strcmp(name, "forward") == 0)
        *code = BTN_EXTRA;
    else
        return -1;
    return 0;
}

static void button(uint32_t code, int pressed) {
    zwlr_virtual_pointer_v1_button(pointer, now_ms(), code,
                                   pressed ? WL_POINTER_BUTTON_STATE_PRESSED : WL_POINTER_BUTTON_STATE_RELEASED);
    zwlr_virtual_pointer_v1_frame(pointer);
}

// A drag along a path at a pointer's report rate: each motion is sent at
// once (flushed), 1/HZ after the previous one.
static const char *drag(char *rest) {
    unsigned hz, w, h, x, y;
    int used = 0;
    if (!rest || sscanf(rest, "%u %u %u%n", &hz, &w, &h, &used) != 3 || hz == 0 || hz > 2000)
        return "usage: drag HZ W H X1 Y1 X2 Y2 ...";
    rest += used;
    struct wl_display *display = wl_proxy_get_display((struct wl_proxy *)pointer);
    const long step = 1000000000L / hz;
    int points = 0;
    const char *error = NULL;
    while (sscanf(rest, "%u %u%n", &x, &y, &used) == 2) {
        rest += used;
        if (x > w || y > h) {
            error = "a point lies outside the layout";
            break;
        }
        if (points > 0) {
            struct timespec pause = {step / 1000000000L, step % 1000000000L};
            nanosleep(&pause, NULL);
        }
        zwlr_virtual_pointer_v1_motion_absolute(pointer, now_ms(), x, y, w, h);
        zwlr_virtual_pointer_v1_frame(pointer);
        if (points == 0)
            button(BTN_LEFT, 1);
        wl_display_flush(display);
        points++;
    }
    if (points > 0)
        button(BTN_LEFT, 0);
    if (!error && points < 2)
        error = "usage: drag HZ W H X1 Y1 X2 Y2 ...";
    return error;
}

static const char *run(char *line) {
    char *rest = NULL, *cmd = strtok_r(line, " ", &rest);
    uint32_t code;
    if (!cmd)
        return "empty command";
    if (strcmp(cmd, "motion") == 0) {
        unsigned x, y, w, h;
        if (sscanf(rest, "%u %u %u %u", &x, &y, &w, &h) != 4 || x > w || y > h)
            return "usage: motion X Y W H";
        zwlr_virtual_pointer_v1_motion_absolute(pointer, now_ms(), x, y, w, h);
        zwlr_virtual_pointer_v1_frame(pointer);
    } else if (strcmp(cmd, "button") == 0) {
        char *name = strtok_r(NULL, " ", &rest), *state = strtok_r(NULL, " ", &rest);
        if (button_code(name, &code) < 0 || !state || (strcmp(state, "press") && strcmp(state, "release")))
            return "usage: button left|right|middle|back|forward press|release";
        button(code, strcmp(state, "press") == 0);
    } else if (strcmp(cmd, "click") == 0) {
        if (button_code(strtok_r(NULL, " ", &rest), &code) < 0)
            return "usage: click [left|right|middle|back|forward]";
        button(code, 1);
        button(code, 0);
    } else if (strcmp(cmd, "scroll") == 0) {
        int steps;
        if (!rest || sscanf(rest, "%d", &steps) != 1)
            return "usage: scroll DY";
        zwlr_virtual_pointer_v1_axis_source(pointer, WL_POINTER_AXIS_SOURCE_WHEEL);
        zwlr_virtual_pointer_v1_axis_discrete(pointer, now_ms(), WL_POINTER_AXIS_VERTICAL_SCROLL,
                                              wl_fixed_from_int(steps * 15), steps);
        zwlr_virtual_pointer_v1_frame(pointer);
    } else if (strcmp(cmd, "key") == 0) {
        if (!rest || !*rest)
            return "usage: key COMBO";
        return press_combo(rest);
    } else if (strcmp(cmd, "keydown") == 0 || strcmp(cmd, "keyup") == 0) {
        return key_state(rest, strcmp(cmd, "keydown") == 0);
    } else if (strcmp(cmd, "type") == 0) {
        return type_text(rest ? rest : "");
    } else if (strcmp(cmd, "drag") == 0) {
        return drag(rest);
    } else if (strcmp(cmd, "hold") == 0) {
        return hold_mods(rest);
    } else {
        return "unknown command";
    }
    return NULL;
}

int main(void) {
    struct wl_display *display = wl_display_connect(NULL);
    if (!display) {
        fprintf(stderr, "isla-sandbox-input: cannot connect to $WAYLAND_DISPLAY\n");
        return 1;
    }
    struct wl_registry *registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registry_listener, NULL);
    wl_display_roundtrip(display);
    if (!seat || !pointer_manager || !keyboard_manager) {
        fprintf(stderr, "isla-sandbox-input: compositor lacks a seat or the virtual pointer/keyboard protocols\n");
        return 1;
    }
    pointer = zwlr_virtual_pointer_manager_v1_create_virtual_pointer(pointer_manager, seat);
    keyboard = zwp_virtual_keyboard_manager_v1_create_virtual_keyboard(keyboard_manager, seat);
    if (upload_keymap() < 0) {
        fprintf(stderr, "isla-sandbox-input: cannot build the keymap\n");
        return 1;
    }
    wl_display_roundtrip(display);
    setvbuf(stdout, NULL, _IOLBF, 0);

    char *line = NULL;
    size_t cap = 0;
    ssize_t len;
    while ((len = getline(&line, &cap, stdin)) >= 0) {
        if (len > 0 && line[len - 1] == '\n')
            line[len - 1] = '\0';
        const char *error = run(line);
        if (wl_display_roundtrip(display) < 0) {
            fprintf(stderr, "isla-sandbox-input: compositor connection lost\n");
            return 1;
        }
        if (error)
            printf("error: %s\n", error);
        else
            printf("ok\n");
    }
    free(line);
    return 0;
}
