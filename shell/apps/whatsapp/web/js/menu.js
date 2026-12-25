/* Settings and Quit entries added to the chat list menu. */
// A copy of the menu's last item, relabelled.
const menuItemLike = (last, id, text, icon, onClick) => {
    const item = last.cloneNode(true);
    item.id = id;
    item.setAttribute("aria-label", text);
    item.tabIndex = -1;
    const glyph = item.querySelector("svg");
    if (glyph) glyph.outerHTML = icon;
    const label = Array.from(item.querySelectorAll("span, div"))
        .reverse()
        .find((el) => el.children.length === 0 && el.textContent.trim());
    if (label) label.textContent = text;
    item.addEventListener("click", (event) => {
        event.preventDefault();
        event.stopPropagation();
        listMenuButton()?.click();
        onClick();
    });
    return item;
};

const addMenuItems = () => {
    const button = listMenuButton();
    if (!button || button.getAttribute("aria-expanded") !== "true") return;
    const menu = document.querySelector("[role=menu]");
    const items = menu ? menu.querySelectorAll("button[role=menuitem]:not([id^=isla-])") : [];
    if (items.length === 0 || menu.querySelector("#isla-quit-item")) return;
    const last = items[items.length - 1];
    if (settingsButton())
        last.before(
            menuItemLike(last, "isla-settings-item", "Settings", ICON_SETTINGS, () => settingsButton()?.click())
        );
    // Stops the background page (and its notifications) until the next
    // Super+W; the shell owns that, so it is only told.
    last.after(menuItemLike(last, "isla-quit-item", "Quit WhatsApp", ICON_QUIT, () => console.info("isla:quit")));
};
