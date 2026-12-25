// status-menu: enhance.

const waitFor = (find, timeout = 3000) =>
    new Promise((resolve) => {
        const started = Date.now();
        const poll = () => {
            const found = find();
            if (found || Date.now() - started > timeout) resolve(found || null);
            else setTimeout(poll, 60);
        };
        poll();
    });

// Slack's status dialog, filled with `label`: Slack's preset of that
// name when it lists one, else the text. Saving is left to Slack's own
// Save button.
const applyPreset = async (label) => {
    const item = statusItem();
    if (!item) return;
    item.click();
    const presets = await waitFor(() => {
        const all = document.querySelectorAll(".p-custom_status_modal__preset_container");
        return all.length > 0 ? all : null;
    });
    const wanted = label.toLowerCase();
    const preset = presets
        ? Array.from(presets).find((el) => el.textContent.trim().toLowerCase().startsWith(wanted))
        : null;
    if (preset) {
        (preset.querySelector("button, [role='button'], [role='option']") || preset).click();
        return;
    }
    const input = await waitFor(() =>
        document.querySelector(
            "[data-qa='custom_status_input_body'] [contenteditable='true'], [data-qa='custom_status_input_body'][contenteditable='true']"
        )
    );
    if (input) {
        input.focus();
        document.execCommand("selectAll", false);
        document.execCommand("insertText", false, label);
    }
};

const enhanceUserMenu = () => {
    const list = menuList();
    if (!list || list.querySelector(":scope > #isla-quit-item")) return;
    // A plain row to copy: no submenu, not the presence row (its label
    // carries markup).
    const template = Array.from(list.querySelectorAll(":scope > .c-menu_item__li")).find((li) => {
        const b = li.querySelector(".c-menu_item__button");
        return b && !b.hasAttribute("aria-haspopup") && !li.querySelector("strong");
    });
    if (!template) return;
    const statusRow = rowOf(list, statusItem());
    if (statusRow) {
        const presets = PRESETS.map((preset) =>
            menuRow(template, preset.id, preset.label, preset.icon, () => {
                applyPreset(preset.label);
            })
        );
        statusRow.after(...presets);
    }
    // The island's toggles close the availability group (status, away,
    // pause notifications), before Slack's Profile and Preferences.
    const dndRow = Array.from(list.children).find((child) => child.querySelector(".p-ia__main_menu__dnd_label"));
    const toggles = [
        toggleRow(template, "isla-pref-pill", "Mention count in the pill", ICON_PILL, "pillCount"),
        toggleRow(template, "isla-pref-banners", "Banners for channels", ICON_BELL, "channelBanners"),
    ];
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
    const buttonOf = (li) => li?.querySelector(".c-menu_item__button") ?? null;
    prependGlyph(
        buttonOf(Array.from(list.children).find((li) => li.querySelector(".c-menu_item__label strong"))),
        ICON_MOON
    );
    prependGlyph(buttonOf(dndRow), ICON_SNOOZE);
    const groups = [[]];
    for (const child of list.children) {
        if (child.matches(".c-menu_separator__li")) groups.push([]);
        else groups[groups.length - 1].push(child);
    }
    const at = groups.findIndex((group) => group.some((li) => li.querySelector("[data-qa='isla-pref-pill']")));
    const account = groups[at + 1] || [];
    if (account.length === 3 && account[2].querySelector(".c-menu_item__link_icon")) {
        prependGlyph(buttonOf(account[0]), ICON_PERSON);
        prependGlyph(buttonOf(account[1]), ICON_GEAR);
    }
    const signOut = groups[at + 2] || [];
    if (signOut.length === 1 && !signOut[0].classList.contains("isla-menu-row"))
        prependGlyph(buttonOf(signOut[0]), ICON_LOGOUT);
};
