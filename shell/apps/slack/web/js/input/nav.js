/*
 * Navigation both looks share: the mouse's Back and Forward, and the workspace keys.
 */
// Back and Forward for the mouse's side buttons, which AppWebView passes
// on: they press Slack's own history arrows in the top bar, so its
// history stays the one it shows. Alt+Left and Alt+Right are Slack's.
const walk = direction => {
    const arrow = document.querySelector(`[data-qa='history_${direction}_button']`);
    if (arrow && arrow.getAttribute("aria-disabled") !== "true")
        arrow.click();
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
