/* Key and pointer handling: shortcuts, palette keys and palette pointer picks. */
const plainCtrl = (event) => event.ctrlKey && !event.altKey && !event.shiftKey && !event.metaKey;
const swallow = (event) => {
    event.preventDefault();
    event.stopImmediatePropagation();
};

// Back and Forward, as in a browser.
const historyKey = (event) => {
    if (
        event.altKey &&
        !event.ctrlKey &&
        !event.shiftKey &&
        !event.metaKey &&
        (event.key === "ArrowLeft" || event.key === "ArrowRight")
    ) {
        swallow(event);
        walk(event.key === "ArrowLeft" ? -1 : 1);
        return true;
    }
    return false;
};

// Ctrl+K toggles the switcher, Ctrl+B the drawer.
const shortcutKey = (event) => {
    const key = event.key.toLowerCase();
    if (plainCtrl(event) && (key === "k" || event.code === "KeyK")) {
        swallow(event);
        togglePalette();
        return true;
    }
    if (plainCtrl(event) && (key === "b" || event.code === "KeyB")) {
        swallow(event);
        toggleFolded();
        return true;
    }
    return false;
};

// While the palette is open: Esc closes, arrows move, Enter opens.
const paletteKey = (event) => {
    if (event.key === "Escape") {
        swallow(event);
        closePalette();
    } else if (event.key === "ArrowDown" || event.key === "ArrowUp") {
        swallow(event);
        moveActive(event.key === "ArrowDown" ? 1 : -1);
    } else if (event.key === "Enter" && !event.shiftKey) {
        swallow(event);
        openActive();
    }
};

const onKeydown = (event) => {
    if (historyKey(event) || shortcutKey(event)) return;
    if (root.classList.contains("isla-palette")) paletteKey(event);
};

// Capture on window runs before WhatsApp's own handlers (and before the
// composer sees Ctrl+B as bold).
listen(window, "keydown", onKeydown, true);

// Typing a new query highlights its first result again.
listen(
    document,
    "input",
    (event) => {
        if (root.classList.contains("isla-palette") && event.target === searchInput()) {
            active = -1;
            pane()?.scrollTo(0, 0);
            schedule();
        }
    },
    true
);

listen(
    document,
    "mouseover",
    (event) => {
        if (!root.classList.contains("isla-palette")) return;
        const row = event.target.closest?.("#pane-side [role=row]");
        if (row && rowCell(row) && rowIndex(row) !== active) {
            active = rowIndex(row);
            paintActive();
        }
    },
    true
);

listen(
    document,
    "mousedown",
    (event) => {
        if (!root.classList.contains("isla-palette") || !event.isTrusted) return;
        const column = listColumn();
        // The dimmed backdrop is the list column's ::before.
        if (event.target === column) {
            swallow(event);
            closePalette();
            return;
        }
        // A result picked with the pointer: WhatsApp opens it on this very
        // mousedown, then the sheet goes.
        const row = event.target.closest?.("#pane-side [role=row]");
        if (row && rowCell(row)) setTimeout(() => closePalette(false), 0);
    },
    true
);
