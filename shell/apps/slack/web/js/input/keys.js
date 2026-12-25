/*
 * Input: Ctrl+B folds the sidebar, the user menu's arrow walk, and nav.js's workspace keys (zoom: web/js/zoom.js).
 */
const plainCtrl = (event) => event.ctrlKey && !event.altKey && !event.shiftKey && !event.metaKey;

// Ctrl+B folds the sidebar away or brings it back.
const foldKey = (event) => {
    if (
        plainCtrl(event) &&
        (event.key.toLowerCase() === "b" || event.code === "KeyB") &&
        root.classList.contains("isla-has-sidebar")
    ) {
        event.preventDefault();
        event.stopImmediatePropagation();
        toggleFolded();
        return true;
    }
    return false;
};

// The user menu's arrows: Slack's own walk skips the island's copied rows
// (presets, toggles, Quit), so while that menu is open alone the island
// walks every row in order, wrapping, and Enter clicks the lit one.
const LIT_ROW = "c-menu_item__button--highlighted";

const menuKey = (event) => {
    const step = { ArrowDown: 1, ArrowUp: -1 }[event.key];
    if (
        (!step && event.key !== "Enter") ||
        event.altKey ||
        event.ctrlKey ||
        event.metaKey ||
        document.querySelectorAll(".c-menu").length !== 1
    )
        return false;
    const list = menuList();
    const rows = list
        ? Array.from(list.querySelectorAll(".c-menu_item__button")).filter(
              (b) => b.getAttribute("aria-disabled") !== "true"
          )
        : [];
    const at = rows.findIndex((b) => b.classList.contains(LIT_ROW));
    if (rows.length === 0 || (!step && at < 0)) return false;
    event.preventDefault();
    event.stopImmediatePropagation();
    if (!step) {
        rows[at].click();
        return true;
    }
    const next = rows[at < 0 ? (step > 0 ? 0 : rows.length - 1) : (at + step + rows.length) % rows.length];
    for (const b of rows) b.classList.remove(LIT_ROW);
    next.classList.add(LIT_ROW);
    next.scrollIntoView({ block: "nearest" });
    return true;
};

// The pointer takes over from the keys: Slack lights its own rows on
// hover, so a copied row lit by the keys lets go.
const menuPointer = (event) => {
    if (event.target.closest?.(".c-menu"))
        for (const b of document.querySelectorAll(`.isla-menu-row .${LIT_ROW}`)) b.classList.remove(LIT_ROW);
};

// The first key family that takes the event ends it.
const onKeydown = (event) => foldKey(event) || teamKey(event) || menuKey(event);

// Capture on window runs before Slack's own handlers (and before the
// composer takes Ctrl+B as bold).
listen(window, "keydown", onKeydown, true);
listen(document, "pointerover", menuPointer, true);
