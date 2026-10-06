/*
 * The status menu: Slack's user menu with the island's presets, toggles, Quit and row glyphs.
 */
// The menu opened from the island's avatar, until it closes.
let menuFromAvatar = false;

const openStatusMenu = () => {
    const user = userButton();
    if (!user)
        return;
    menuFromAvatar = true;
    user.click();
    schedule();
};

// The list that holds the user menu's rows, and the row holding `el`.
const menuList = () => {
    let el = statusItem();
    while (el && el !== document.body) {
        if (el.querySelector(":scope > .c-menu_item__li"))
            return el;
        el = el.parentElement;
    }
    return null;
};
const rowOf = (list, el) => Array.from(list.children).find(child => child.contains(el)) || null;

const closeMenu = () => {
    const target = document.activeElement && document.activeElement !== document.body ? document.activeElement : (menuList() || document.body);
    target.dispatchEvent(new KeyboardEvent("keydown", {
        key: "Escape",
        code: "Escape",
        keyCode: 27,
        which: 27,
        bubbles: true,
        cancelable: true
    }));
};

// A glyph in a row's icon column, unless it has one.
const prependGlyph = (buttonEl, icon) => {
    if (!buttonEl || buttonEl.querySelector(":scope > .c-menu_item__icon"))
        return;
    const glyph = document.createElement("span");
    glyph.className = "c-menu_item__icon isla-menu-icon";
    glyph.innerHTML = icon;
    buttonEl.prepend(glyph);
};

// A copy of one of Slack's plain rows, relabelled. Copies carry none of
// React's handlers: only the listener added here runs.
const menuRow = (template, id, label, icon, onClick, checked) => {
    const row = template.cloneNode(true);
    row.id = id;
    row.classList.add("isla-menu-row");
    for (const el of row.querySelectorAll("[id]"))
        el.removeAttribute("id");
    const buttonEl = row.querySelector(".c-menu_item__button") || row;
    buttonEl.classList.remove("c-menu_item__button--highlighted", "c-menu_item__button--with_submenu", "c-menu_item__button--checked", "c-menu_item__button--danger");
    buttonEl.removeAttribute("aria-haspopup");
    buttonEl.setAttribute("data-qa", id);
    buttonEl.setAttribute("aria-label", label);
    // Slack's icon, shortcut, tag and badge slots go; the label stays.
    const labelEl = buttonEl.querySelector(".c-menu_item__label");
    for (const child of Array.from(buttonEl.children))
        if (child !== labelEl && !child.contains(labelEl))
            child.remove();
    if (labelEl)
        labelEl.textContent = label;
    else
        buttonEl.textContent = label;
    if (icon)
        prependGlyph(buttonEl, icon);
    if (checked !== undefined) {
        buttonEl.setAttribute("role", "menuitemcheckbox");
        const knob = document.createElement("span");
        knob.className = "isla-switch";
        buttonEl.append(knob);
    }
    const target = checked !== undefined ? buttonEl : row;
    if (checked !== undefined) {
        buttonEl.setAttribute("aria-checked", String(checked));
        row.setAttribute("aria-checked", String(checked));
    }
    row.addEventListener("click", event => {
        event.preventDefault();
        event.stopPropagation();
        onClick(target, row);
    });
    return row;
};

const separatorLike = list => {
    const sep = list.querySelector(":scope > .c-menu_separator__li");
    if (!sep)
        return null;
    const copy = sep.cloneNode(true);
    copy.classList.add("isla-menu-row");
    return copy;
};

const setPref = (key, value) => {
    state[key] = value;
    console.info(`isla:pref:${key}:${value ? 1 : 0}`);
};

const toggleRow = (template, id, label, icon, key) => menuRow(template, id, label, icon, (target, row) => {
    const value = !state[key];
    setPref(key, value);
    target.setAttribute("aria-checked", String(value));
    row.setAttribute("aria-checked", String(value));
}, state[key]);

const waitFor = (find, timeout = 3000) => new Promise(resolve => {
    const started = Date.now();
    const poll = () => {
        const found = find();
        if (found || Date.now() - started > timeout)
            resolve(found || null);
        else
            setTimeout(poll, 60);
    };
    poll();
});

// Slack's status dialog, filled with `label`: Slack's preset of that
// name when it lists one, else the text. Saving is left to Slack's own
// Save button.
const applyPreset = async label => {
    const item = statusItem();
    if (!item)
        return;
    item.click();
    const presets = await waitFor(() => {
        const all = document.querySelectorAll(".p-custom_status_modal__preset_container");
        return all.length > 0 ? all : null;
    });
    const wanted = label.toLowerCase();
    const preset = presets ? Array.from(presets).find(el => el.textContent.trim().toLowerCase().startsWith(wanted)) : null;
    if (preset) {
        (preset.querySelector("button, [role='button'], [role='option']") || preset).click();
        return;
    }
    const input = await waitFor(() => document.querySelector("[data-qa='custom_status_input_body'] [contenteditable='true'], [data-qa='custom_status_input_body'][contenteditable='true']"));
    if (input) {
        input.focus();
        document.execCommand("selectAll", false);
        document.execCommand("insertText", false, label);
    }
};

const enhanceUserMenu = () => {
    const list = menuList();
    if (!list || list.querySelector(":scope > #isla-quit-item"))
        return;
    // A plain row to copy: no submenu, not the presence row (its label
    // carries markup).
    const template = Array.from(list.querySelectorAll(":scope > .c-menu_item__li")).find(li => {
        const b = li.querySelector(".c-menu_item__button");
        return b && !b.hasAttribute("aria-haspopup") && !li.querySelector("strong");
    });
    if (!template)
        return;
    const statusRow = rowOf(list, statusItem());
    if (statusRow) {
        const presets = PRESETS.map(preset => menuRow(template, preset.id, preset.label, preset.icon, () => {
            applyPreset(preset.label);
        }));
        statusRow.after(...presets);
    }
    // The island's toggles close the availability group (status, away,
    // pause notifications), before Slack's Profile and Preferences.
    const dndRow = Array.from(list.children).find(child => child.querySelector(".p-ia__main_menu__dnd_label"));
    const toggles = [toggleRow(template, "isla-pref-pill", "Mention count in the pill", ICON_PILL, "pillCount"), toggleRow(template, "isla-pref-banners", "Banners for channels", ICON_BELL, "channelBanners")];
    const separator = separatorLike(list);
    if (dndRow) {
        dndRow.after(...(separator ? [separator] : []), ...toggles);
    } else {
        list.append(...(separator ? [separator] : []), ...toggles);
    }
    // Quit stops the background page (and its notifications) until the
    // next Super+A; the shell owns that, so it is only told.
    const quit = menuRow(template, "isla-quit-item", "Quit Slack", ICON_QUIT, () => {
        closeMenu();
        console.info("isla:quit");
    });
    const tail = separatorLike(list);
    list.append(...(tail ? [tail] : []), quit);
    glyphSlackRows(list, dndRow);
};

// Slack's own rows have an empty icon column; the island fills the ones
// it can tell apart: away (its label carries markup), the notifications
// submenu, then by shape the account group after the island's toggles
// (profile, preferences, the account page with its link icon) and the
// one-row sign-out group after it. Any other shape is left without.
const glyphSlackRows = (list, dndRow) => {
    const buttonOf = li => li?.querySelector(".c-menu_item__button") ?? null;
    prependGlyph(buttonOf(Array.from(list.children).find(li => li.querySelector(".c-menu_item__label strong"))), ICON_MOON);
    prependGlyph(buttonOf(dndRow), ICON_SNOOZE);
    const groups = [[]];
    for (const child of list.children) {
        if (child.matches(".c-menu_separator__li"))
            groups.push([]);
        else
            groups[groups.length - 1].push(child);
    }
    const at = groups.findIndex(group => group.some(li => li.querySelector("[data-qa='isla-pref-pill']")));
    const account = groups[at + 1] || [];
    if (account.length === 3 && account[2].querySelector(".c-menu_item__link_icon")) {
        prependGlyph(buttonOf(account[0]), ICON_PERSON);
        prependGlyph(buttonOf(account[1]), ICON_GEAR);
    }
    const signOut = groups[at + 2] || [];
    if (signOut.length === 1 && !signOut[0].classList.contains("isla-menu-row"))
        prependGlyph(buttonOf(signOut[0]), ICON_LOGOUT);
};
