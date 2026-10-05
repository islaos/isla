/* The Ctrl+K switcher: WhatsApp's search as a palette sheet, its highlight and opening. */
// The highlighted result, by its list index; -1 is "the first one".
let active = -1;
let paletteFocus = null;

// Marks the highlighted row; when it is gone (a new query, the list
// scrolled it out of the render) the next rendered one takes over.
const paintActive = () => {
    const rows = chatRows();
    let current = rows.find(row => rowIndex(row) === active);
    if (!current && rows.length > 0) {
        current = rows.find(row => rowIndex(row) >= active) || rows[0];
        active = rowIndex(current);
    }
    for (const row of pane()?.querySelectorAll("[role=row][data-isla-active]") ?? [])
        if (row !== current)
            row.removeAttribute("data-isla-active");
    if (current && !current.hasAttribute("data-isla-active"))
        current.setAttribute("data-isla-active", "");
    return current;
};

const moveActive = step => {
    const rows = chatRows();
    if (rows.length === 0)
        return;
    const at = rows.findIndex(row => rowIndex(row) === active);
    const next = rows[Math.max(0, Math.min(rows.length - 1, at < 0 ? 0 : at + step))];
    active = rowIndex(next);
    paintActive()?.scrollIntoView({
        block: "nearest"
    });
};

const openPalette = () => {
    const input = searchInput();
    if (!input)
        return;
    paletteFocus = document.activeElement;
    setSearch("");
    active = -1;
    root.classList.add("isla-palette");
    pane()?.scrollTo(0, 0);
    input.focus();
    paintActive();
};

// WhatsApp's own Esc in the search box: it clears the query, closes
// the recent searches the empty box shows and leaves the box.
const clearSearch = () => {
    const input = searchInput();
    if (!input)
        return;
    input.dispatchEvent(new KeyboardEvent("keydown", {
        key: "Escape",
        code: "Escape",
        keyCode: 27,
        which: 27,
        bubbles: true,
        cancelable: true
    }));
    setSearch("");
    if (document.activeElement === input)
        input.blur();
};

const closePalette = (refocus = true) => {
    if (!root.classList.contains("isla-palette"))
        return;
    root.classList.remove("isla-palette");
    for (const row of document.querySelectorAll("[data-isla-active]"))
        row.removeAttribute("data-isla-active");
    // The class is gone, so the key handler in keys.js lets this Esc through.
    clearSearch();
    const input = searchInput();
    if (refocus && paletteFocus && paletteFocus.isConnected && paletteFocus !== document.body && paletteFocus !== input)
        paletteFocus.focus();
    paletteFocus = null;
    sync();
};

const togglePalette = () => root.classList.contains("isla-palette") ? closePalette() : openPalette();

const openActive = () => {
    const row = paintActive();
    if (row && openRow(row))
        // WhatsApp moves focus to the chat it opened.
        setTimeout(() => closePalette(false), 0);
};
