/*
 * The status menu: the top bar avatar and Slack's user menu placed under it.
 */
// The menu opened from the island's avatar, until it closes.
let menuFromAvatar = false;

const initials = name => {
    const words = name.replace(/[^\p{L}\p{N}\s]/gu, "").trim().split(/\s+/).filter(Boolean);
    return ((words[0]?.[0] || "") + (words[1]?.[0] || "")).toUpperCase() || "?";
};

const presenceOf = el => {
    const dot = el?.querySelector(".c-presence");
    if (!dot)
        return "";
    if (dot.matches("[class*='c-presence--active']"))
        return "active";
    return "away";
};

const syncAvatar = avatar => {
    const user = userButton();
    const img = user?.querySelector("img");
    const src = img && img.complete && img.naturalWidth > 0 ? (img.currentSrc || img.src) : "";
    const label = user?.getAttribute("aria-label") || "";
    const current = avatar.firstElementChild;
    if (src) {
        if (current?.tagName !== "IMG" || current.src !== src) {
            const picture = document.createElement("img");
            picture.src = src;
            picture.alt = "";
            picture.draggable = false;
            avatar.replaceChildren(picture);
        }
    } else {
        const letters = initials(label.replace(/^[^:]*:\s*/, ""));
        if (current?.className !== "isla-initials" || current.textContent !== letters) {
            const span = document.createElement("span");
            span.className = "isla-initials";
            span.textContent = letters;
            avatar.replaceChildren(span);
        }
    }
    const presence = presenceOf(user);
    if (avatar.dataset.presence !== presence)
        avatar.dataset.presence = presence;
    const title = label ? `${label} (status and notifications)` : "Status and notifications";
    if (avatar.title !== title) {
        avatar.title = title;
        avatar.setAttribute("aria-label", title);
    }
};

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
    if (icon) {
        const glyph = document.createElement("span");
        glyph.className = "c-menu_item__icon isla-menu-icon";
        glyph.innerHTML = icon;
        buttonEl.prepend(glyph);
    }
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
};

// Slack anchors its user menu to the tab rail's avatar; opened from the
// island's avatar it moves under that one. Slack rewrites the popover's
// inline position when it re-measures, so the popover is watched while
// it is open and put back each time.
let placed = null;
const placeObserver = new MutationObserver(() => placeUserMenu());
cleanups.push(() => placeObserver.disconnect());

const placeUserMenu = () => {
    const item = statusItem();
    const avatar = document.getElementById("isla-avatar");
    const content = item?.closest(".c-popover__content, .ReactModal__Content") ?? null;
    if (!item)
        menuFromAvatar = false;
    if (!menuFromAvatar || !avatar || !content) {
        if (placed) {
            placeObserver.disconnect();
            placed = null;
        }
        return;
    }
    if (placed !== content) {
        placeObserver.disconnect();
        placeObserver.observe(content, {
            attributes: true,
            attributeFilter: ["style"]
        });
        placed = content;
    }
    const anchor = avatar.getBoundingClientRect();
    const width = content.getBoundingClientRect().width;
    const left = `${Math.round(Math.max(8, Math.min(window.innerWidth - width - 8, anchor.right - width)))}px`;
    const top = Math.round(anchor.bottom + 6);
    const wanted = {
        left,
        top: `${top}px`,
        bottom: "auto",
        "max-height": `${Math.round(window.innerHeight - top - 8)}px`,
        "overflow-y": "auto"
    };
    // Only what differs is written, so the observer settles.
    for (const [name, value] of Object.entries(wanted))
        if (content.style.getPropertyValue(name) !== value || content.style.getPropertyPriority(name) !== "important")
            content.style.setProperty(name, value, "important");
};
