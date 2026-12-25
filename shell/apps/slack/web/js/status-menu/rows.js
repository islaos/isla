/*
 * The status menu: Slack's user menu with the island's presets, toggles, Quit and row glyphs.
 */
// The menu opened from the island's avatar, until it closes.
let menuFromAvatar = false;

const openStatusMenu = () => {
    const user = userButton();
    if (!user) return;
    menuFromAvatar = true;
    user.click();
    schedule();
};

// The list that holds the user menu's rows, and the row holding `el`.
const menuList = () => {
    let el = statusItem();
    while (el && el !== document.body) {
        if (el.querySelector(":scope > .c-menu_item__li")) return el;
        el = el.parentElement;
    }
    return null;
};
const rowOf = (list, el) => Array.from(list.children).find((child) => child.contains(el)) || null;

const closeMenu = () => {
    const target =
        document.activeElement && document.activeElement !== document.body
            ? document.activeElement
            : menuList() || document.body;
    target.dispatchEvent(
        new KeyboardEvent("keydown", {
            key: "Escape",
            code: "Escape",
            keyCode: 27,
            which: 27,
            bubbles: true,
            cancelable: true,
        })
    );
};

// A glyph in a row's icon column, unless it has one.
const prependGlyph = (buttonEl, icon) => {
    if (!buttonEl || buttonEl.querySelector(":scope > .c-menu_item__icon")) return;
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
    for (const el of row.querySelectorAll("[id]")) el.removeAttribute("id");
    const buttonEl = row.querySelector(".c-menu_item__button") || row;
    buttonEl.classList.remove(
        "c-menu_item__button--highlighted",
        "c-menu_item__button--with_submenu",
        "c-menu_item__button--checked",
        "c-menu_item__button--danger"
    );
    buttonEl.removeAttribute("aria-haspopup");
    buttonEl.setAttribute("data-qa", id);
    buttonEl.setAttribute("aria-label", label);
    // Slack's icon, shortcut, tag and badge slots go; the label stays.
    const labelEl = buttonEl.querySelector(".c-menu_item__label");
    for (const child of Array.from(buttonEl.children))
        if (child !== labelEl && !child.contains(labelEl)) child.remove();
    if (labelEl) labelEl.textContent = label;
    else buttonEl.textContent = label;
    if (icon) prependGlyph(buttonEl, icon);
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
    row.addEventListener("click", (event) => {
        event.preventDefault();
        event.stopPropagation();
        onClick(target, row);
    });
    return row;
};

const separatorLike = (list) => {
    const sep = list.querySelector(":scope > .c-menu_separator__li");
    if (!sep) return null;
    const copy = sep.cloneNode(true);
    copy.classList.add("isla-menu-row");
    return copy;
};

const setPref = (key, value) => {
    state[key] = value;
    console.info(`isla:pref:${key}:${value ? 1 : 0}`);
};

const toggleRow = (template, id, label, icon, key) =>
    menuRow(
        template,
        id,
        label,
        icon,
        (target, row) => {
            const value = !state[key];
            setPref(key, value);
            target.setAttribute("aria-checked", String(value));
            row.setAttribute("aria-checked", String(value));
        },
        state[key]
    );
