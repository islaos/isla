// The files the palette writer renders for each app it recolors: colors.json, Hyprland's borders, Ghostty, Qt, btop, kitty and Helix.
.pragma library

.import "../theme/color.js" as Color

// Each target is {id, paths: [relative to XDG_CONFIG_HOME], render(roles)}
// returning the files' texts in the same order. `roles` is one mode of a
// palette (palettes.js) with its terminal colors. GTK has no file: the
// writer sets its dconf keys (gtk-theme, color-scheme).

function strip(c) {
    const s = String(c).toLowerCase();
    return s.startsWith("#") ? s.slice(1) : s;
}

// Hyprland's rgba(rrggbbaa) at `a` (0 to 1).
function hyprRgba(c, a) {
    const v = Color.parse(c);
    return "rgba(" + strip(c).slice(0, 6) + Color.hex2(v ? a : 0) + ")";
}

// colors.json: the island's palette file (ThemeColors), the
// Material-style role keys.
function colorsJson(r) {
    const keys = [
        "primary",
        "on_primary",
        "secondary",
        "tertiary",
        "surface",
        "surface_container",
        "surface_container_high",
        "on_surface",
        "on_surface_variant",
        "outline",
        "error",
    ];
    const out = {
        mode: r.mode,
    };
    for (const k of keys) out[k] = r[k];
    return JSON.stringify(out, null, 2) + "\n";
}

// The two border keywords: a neutral ring on the focused window (the
// text color at 25%), none on the rest.
function borders(r) {
    return {
        active: hyprRgba(r.on_surface, 0.25),
        inactive: hyprRgba(r.surface, 0),
    };
}

function hyprland(r) {
    const b = borders(r);
    return [
        "-- Rendered by Isla's palette writer on every palette or mode change.\n", // i18n: not text
        "hl.config({\n",
        "  general = {\n", // i18n: not text
        "    col = {\n", // i18n: not text
        '      active_border = "' + b.active + '",\n', // i18n: not text
        '      inactive_border = "' + b.inactive + '",\n', // i18n: not text
        "    },\n",
        "  },\n",
        "})\n",
    ].join("");
}

function ghostty(r) {
    const t = r.terminal;
    const lines = ["# Rendered by Isla's palette writer: `theme = isla` in the Ghostty config."]; // i18n: not text
    t.normal.concat(t.bright).forEach((c, i) => lines.push(`palette = ${i}=${c}`)); // i18n: not text
    lines.push(
        `background = ${t.background}`, // i18n: not text
        `foreground = ${t.foreground}`, // i18n: not text
        `cursor-color = ${t.cursor}`, // i18n: not text
        `cursor-text = ${t.cursorText}`, // i18n: not text
        `selection-background = ${t.selectionBg}`, // i18n: not text
        `selection-foreground = ${t.selectionFg}` // i18n: not text
    );
    return lines.join("\n") + "\n";
}

function kitty(r) {
    const t = r.terminal;
    const lines = ["# Rendered by Isla's palette writer: `include isla-colors.conf` in kitty.conf."]; // i18n: not text
    lines.push(
        `background ${t.background}`, // i18n: not text
        `foreground ${t.foreground}`, // i18n: not text
        `cursor ${t.cursor}`, // i18n: not text
        `cursor_text_color ${t.cursorText}`, // i18n: not text
        `selection_background ${t.selectionBg}`, // i18n: not text
        `selection_foreground ${t.selectionFg}`, // i18n: not text
        `active_border_color ${r.primary}`, // i18n: not text
        `url_color ${r.primary}` // i18n: not text
    );
    t.normal.concat(t.bright).forEach((c, i) => lines.push(`color${i} ${c}`)); // i18n: not text
    return lines.join("\n") + "\n";
}

// qt6ct's color scheme: 21 roles per group, in QPalette::ColorRole order
// (WindowText, Button, Light, Midlight, Dark, Mid, Text, BrightText,
// ButtonText, Base, Window, Shadow, Highlight, HighlightedText, Link,
// LinkVisited, AlternateBase, NoRole, ToolTipBase, ToolTipText,
// PlaceholderText).
function qt(r) {
    const m = (a, b, t) => Color.css(Color.mix(Color.parse(a), Color.parse(b), t));
    const dim = m(r.on_surface, r.surface, 0.45);
    const row = (text) =>
        [
            text,
            r.surface_container_high,
            m(r.surface, "#ffffff", 0.3),
            m(r.surface, "#ffffff", 0.15),
            m(r.surface, "#000000", 0.3),
            m(r.surface, "#000000", 0.15),
            text,
            "#ffffff",
            text,
            r.surface_container,
            r.surface,
            "#000000",
            r.primary,
            r.on_primary,
            r.primary,
            r.secondary,
            r.surface_container_high,
            "#000000",
            r.surface_container_high,
            r.on_surface,
            dim,
        ]
            .map((c) => "#ff" + strip(c))
            .join(", ");
    return [
        "[ColorScheme]",
        "active_colors=" + row(r.on_surface),
        "disabled_colors=" + row(dim),
        "inactive_colors=" + row(r.on_surface),
        "",
    ].join("\n");
}

function btop(r) {
    const t = r.terminal;
    const pairs = [
        ["main_bg", r.surface],
        ["main_fg", r.on_surface],
        ["title", r.on_surface],
        ["hi_fg", r.primary],
        ["selected_bg", r.surface_container_high],
        ["selected_fg", r.primary],
        ["inactive_fg", r.outline],
        ["graph_text", r.on_surface_variant],
        ["meter_bg", r.surface_container_high],
        ["proc_misc", r.secondary],
        ["cpu_box", r.outline],
        ["mem_box", r.outline],
        ["net_box", r.outline],
        ["proc_box", r.outline],
        ["div_line", r.outline],
        ["temp_start", t.normal[2]],
        ["temp_mid", t.normal[3]],
        ["temp_end", t.normal[1]],
        ["cpu_start", r.primary],
        ["cpu_mid", r.secondary],
        ["cpu_end", r.tertiary],
        ["free_start", t.normal[2]],
        ["free_mid", t.normal[2]],
        ["free_end", t.bright[2]],
        ["cached_start", t.normal[4]],
        ["cached_mid", t.normal[4]],
        ["cached_end", t.bright[4]],
        ["available_start", t.normal[3]],
        ["available_mid", t.normal[3]],
        ["available_end", t.bright[3]],
        ["used_start", t.normal[1]],
        ["used_mid", t.normal[1]],
        ["used_end", t.bright[1]],
        ["download_start", r.primary],
        ["download_mid", r.secondary],
        ["download_end", r.tertiary],
        ["upload_start", r.primary],
        ["upload_mid", r.secondary],
        ["upload_end", r.tertiary],
        ["process_start", r.primary],
        ["process_mid", r.secondary],
        ["process_end", r.tertiary],
    ];
    return (
        '# Rendered by Isla\'s palette writer: color_theme = "isla" in btop.conf.\n' + // i18n: not text
        pairs.map(([k, v]) => `theme[${k}]="${v}"`).join("\n") +
        "\n"
    );
}

function helix(r) {
    const t = r.terminal;
    const lines = [
        "# Rendered by Isla's palette writer: theme = \"isla\" in Helix's config.toml.", // i18n: not text
        `"ui.background" = { bg = "surface" }`, // i18n: not text
        `"ui.text" = "ink"`, // i18n: not text
        `"ui.text.focus" = { fg = "ink", modifiers = ["bold"] }`, // i18n: not text
        `"ui.selection" = { bg = "raised" }`, // i18n: not text
        `"ui.cursor" = { fg = "surface", bg = "dim" }`, // i18n: not text
        `"ui.cursor.primary" = { fg = "on_accent", bg = "accent" }`, // i18n: not text
        `"ui.linenr" = "line"`, // i18n: not text
        `"ui.linenr.selected" = "ink"`, // i18n: not text
        `"ui.statusline" = { fg = "ink", bg = "raised" }`, // i18n: not text
        `"ui.statusline.inactive" = { fg = "dim", bg = "surface" }`, // i18n: not text
        `"ui.popup" = { bg = "raised" }`, // i18n: not text
        `"ui.menu" = { fg = "ink", bg = "raised" }`, // i18n: not text
        `"ui.menu.selected" = { fg = "on_accent", bg = "accent" }`, // i18n: not text
        `"ui.virtual" = "line"`, // i18n: not text
        `"comment" = { fg = "dim", modifiers = ["italic"] }`, // i18n: not text
        `"keyword" = "accent"`, // i18n: not text
        `"function" = "blue"`, // i18n: not text
        `"type" = "yellow"`, // i18n: not text
        `"string" = "green"`, // i18n: not text
        `"constant" = "tertiary"`, // i18n: not text
        `"variable.builtin" = "red"`, // i18n: not text
        `"error" = "error"`, // i18n: not text
        `"warning" = "yellow"`, // i18n: not text
        `"info" = "accent"`, // i18n: not text
        `"hint" = "dim"`, // i18n: not text
        `"diff.plus" = "green"`, // i18n: not text
        `"diff.minus" = "red"`, // i18n: not text
        `"diff.delta" = "yellow"`, // i18n: not text
        "",
        "[palette]",
        `surface = "${r.surface}"`, // i18n: not text
        `raised = "${r.surface_container_high}"`, // i18n: not text
        `ink = "${r.on_surface}"`, // i18n: not text
        `dim = "${r.on_surface_variant}"`, // i18n: not text
        `line = "${r.outline}"`, // i18n: not text
        `accent = "${r.primary}"`, // i18n: not text
        `on_accent = "${r.on_primary}"`, // i18n: not text
        `tertiary = "${r.tertiary}"`, // i18n: not text
        `error = "${r.error}"`, // i18n: not text
        `red = "${t.normal[1]}"`, // i18n: not text
        `green = "${t.normal[2]}"`, // i18n: not text
        `yellow = "${t.normal[3]}"`, // i18n: not text
        `blue = "${t.normal[4]}"`, // i18n: not text
    ];
    return lines.join("\n") + "\n";
}

// Every target the writer knows, in the settings' order. `gtk` writes no
// file; `live` names the writer's live reload for it.
const targets = [
    {
        id: "hyprland",
        paths: ["hypr/isla-colors.lua"],
        render: (r) => [hyprland(r)],
    },
    {
        id: "isla",
        paths: ["isla/colors.json"],
        render: (r) => [colorsJson(r)],
    },
    {
        id: "gtk",
        paths: [],
        render: () => [],
    },
    {
        id: "ghostty",
        paths: ["ghostty/themes/isla"],
        render: (r) => [ghostty(r)],
    },
    {
        id: "qt",
        paths: ["qt6ct/colors/isla.conf"],
        render: (r) => [qt(r)],
    },
    {
        id: "btop",
        paths: ["btop/themes/isla.theme"],
        render: (r) => [btop(r)],
    },
    {
        id: "kitty",
        paths: ["kitty/isla-colors.conf"],
        render: (r) => [kitty(r)],
    },
    {
        id: "helix",
        paths: ["helix/themes/isla.toml"],
        render: (r) => [helix(r)],
    },
];

// [{path, text}] for the targets that are on (`on` maps id to bool).
function files(roles, on) {
    const out = [];
    for (const t of targets) {
        if (!on[t.id]) continue;
        const texts = t.render(roles);
        t.paths.forEach((p, i) =>
            out.push({
                path: p,
                text: texts[i],
            })
        );
    }
    return out;
}
