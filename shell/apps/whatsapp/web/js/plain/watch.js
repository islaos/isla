/* WhatsApp in its own look: the chats opened are kept for Back and Forward, and nothing on the page is touched. */

// The rest of the look's partials (drawer, palette, recents, menu) stay
// out; switcher.js and history.js only declare what a walk uses.
const plainObserver = new MutationObserver(trackChat);
plainObserver.observe(document, {
    childList: true,
    subtree: true,
    characterData: true,
});
cleanups.push(() => plainObserver.disconnect());

listen(
    window,
    "keydown",
    (event) => {
        if (
            event.altKey &&
            !event.ctrlKey &&
            !event.shiftKey &&
            !event.metaKey &&
            (event.key === "ArrowLeft" || event.key === "ArrowRight")
        ) {
            event.preventDefault();
            event.stopImmediatePropagation();
            walk(event.key === "ArrowLeft" ? -1 : 1);
        }
    },
    true
);

window.__isla = {
    dispose() {
        for (const cleanup of cleanups.splice(0)) cleanup();
        delete window.__isla;
    },
    back,
    forward,
};
