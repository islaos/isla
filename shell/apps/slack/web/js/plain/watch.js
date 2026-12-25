/*
 * Slack as it ships: the counts and workspaces reported on every render, and the workspace keys.
 */
// The isla look's sync.js, cut to what the island reads off the page:
// Slack keeps its own look, so nothing here touches the page.
let plainScheduled = 0;

const plainSchedule = () => {
    if (!plainScheduled)
        plainScheduled = setTimeout(() => {
            plainScheduled = 0;
            reportCounts();
        }, 50);
};

const plainObserver = new MutationObserver(plainSchedule);
plainObserver.observe(document, {
    childList: true,
    subtree: true,
    characterData: true,
    attributes: true,
    attributeFilter: ["class", "data-team-active", "src", "aria-label"],
});
cleanups.push(
    () => plainObserver.disconnect(),
    () => clearTimeout(plainScheduled)
);
listen(window, "keydown", teamKey, true);
