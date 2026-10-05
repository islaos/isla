/*
 * History: Back and Forward on Slack's own history arrows.
 */
// Back and Forward for the mouse's side buttons, which AppWebView passes
// on: they press Slack's own history arrows in the top bar, so its
// history stays the one it shows. Alt+Left and Alt+Right are Slack's.
const walk = direction => {
    const arrow = document.querySelector(`[data-qa='history_${direction}_button']`);
    if (arrow && arrow.getAttribute("aria-disabled") !== "true")
        arrow.click();
};
