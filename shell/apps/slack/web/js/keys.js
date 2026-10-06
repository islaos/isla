/*
 * Keys: Ctrl+B folds the sidebar, then workspace switching (zoom is the shared web/js/zoom.js).
 */
const plainCtrl = event => event.ctrlKey && !event.altKey && !event.shiftKey && !event.metaKey;

// Ctrl+B folds the sidebar away or brings it back.
const foldKey = event => {
    if (plainCtrl(event) && (event.key.toLowerCase() === "b" || event.code === "KeyB") && root.classList.contains("isla-has-sidebar")) {
        event.preventDefault();
        event.stopImmediatePropagation();
        toggleFolded();
        return true;
    }
    return false;
};

// Ctrl+1..9 and Ctrl+Shift+[ / ] (the two keys after P) switch
// workspaces while there are several.
const teamKey = event => {
    if (event.ctrlKey && !event.altKey && !event.metaKey && teamItems().length > 1) {
        const digit = /^Digit([1-9])$/.exec(event.code);
        const step = !event.shiftKey ? 0 : event.code === "BracketLeft" ? -1 : event.code === "BracketRight" ? 1 : 0;
        const target = digit && !event.shiftKey ? teamItems()[Number(digit[1]) - 1] : null;
        if (target || step) {
            event.preventDefault();
            event.stopImmediatePropagation();
            if (target)
                target.click();
            else
                switchTeamBy(step);
            return true;
        }
    }
    return false;
};

// The first key family that takes the event ends it.
const onKeydown = event => foldKey(event) || teamKey(event);

// Capture on window runs before Slack's own handlers (and before the
// composer takes Ctrl+B as bold).
listen(window, "keydown", onKeydown, true);
