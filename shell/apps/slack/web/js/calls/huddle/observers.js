// huddle: observers.

const watchedDocs = new WeakSet();

// Follows the huddle parts mounted now: their attributes and text.
const retargetHuddle = () => {
    const targets = [HUDDLE.footer, HUDDLE.header, HUDDLE.invite, HUDDLE.window].map(huddleFind).filter(Boolean);
    for (const doc of huddleDocs())
        if (doc !== document && !watchedDocs.has(doc)) {
            watchedDocs.add(doc);
            mountObserver.observe(doc, { childList: true, subtree: true });
            doc.addEventListener("click", noteInviteClick, true);
        }
    if (targets.length === huddle.targets.length && targets.every((el, i) => el === huddle.targets[i])) return;
    huddle.targets = targets;
    partObserver.disconnect();
    for (const el of targets)
        partObserver.observe(el, {
            subtree: true,
            childList: true,
            characterData: true,
            attributes: true,
            attributeFilter: ["class", "aria-label", "src"],
        });
};

const scanHuddle = () => {
    clearTimeout(huddle.timer);
    huddle.timer = 0;
    huddle.scannedAt = Date.now();
    reportHuddle();
    reportInvite();
    retargetHuddle();
};

// A pending timer that is late (hidden page) does not hold a due scan.
const scheduleHuddle = () => {
    const wait = huddle.scannedAt + HUDDLE_THROTTLE - Date.now();
    if (wait <= 0) scanHuddle();
    else if (!huddle.timer) huddle.timer = setTimeout(scanHuddle, wait);
};

const mountObserver = new MutationObserver(scheduleHuddle);
const partObserver = new MutationObserver(scheduleHuddle);
mountObserver.observe(document.body || document.documentElement, { childList: true, subtree: true });
listen(document, "click", noteInviteClick, true);

// Slack's windows (the huddle window, an invite) are same-origin popups
// it renders into: keep them so the scans read them too.
const pageOpen = window.open;
window.open = function (...args) {
    const win = pageOpen.apply(this, args);
    if (win) {
        huddleWindows.add(win);
        scheduleHuddle();
    }
    return win;
};

cleanups.push(() => {
    window.open = pageOpen;
    mountObserver.disconnect();
    partObserver.disconnect();
    clearTimeout(huddle.timer);
    clearTimeout(huddle.gone);
    stopHuddleClock();
    for (const doc of huddleDocs()) doc.removeEventListener("click", noteInviteClick, true);
});

const pressHuddle = (selector) => {
    const el = huddleFind(selector);
    if (!el) return false;
    el.click();
    return true;
};

const huddleApi = {
    mute: () => pressHuddle(HUDDLE.mic),
    video: () => pressHuddle(HUDDLE.camera),
    share: () => pressHuddle(HUDDLE.share),
    leave: () => pressHuddle(HUDDLE.leave),
    join() {
        const pressed = pressHuddle(HUDDLE.join);
        if (pressed) huddle.inviteAction = "answered";
        return pressed;
    },
    decline() {
        const pressed = pressHuddle(HUDDLE.decline);
        if (pressed) huddle.inviteAction = "declined";
        return pressed;
    },
};

scheduleHuddle();
