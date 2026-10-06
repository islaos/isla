/*
 * Huddles for the island: watches Slack's huddle UI, reports it, presses its controls.
 *
 * Console messages, on change only (SlackCalls.qml reads them):
 *   isla:huddle:<json>                 {live, team, channel, people, muted, video, sharing}
 *   isla:huddle:end                    the huddle went away (left, ended, reload)
 *   isla:huddle:invite:<json>          {id, from: {name, avatar}, channel, team}
 *   isla:huddle:invite-gone:<why>      answered (joined here or the huddle went
 *                                      live right after), declined, or missed
 * window.__isla.huddle.{mute, video, share, leave, join, decline}() click
 * Slack's own control and return false when it is not there. A body
 * observer (child lists only) notices the huddle UI mounting; a second one
 * watches only the mounted huddle parts' attributes (speaking, mute); both
 * rescan at most every 250 ms, the first change right in the observer's
 * callback: a hidden page (the island's usual case) runs timers seconds
 * late, so a timer only catches the changes that follow within 250 ms.
 * While live, the bar shows a clock counted from the first live report
 * (Slack shows none).
 */
const HUDDLE_THROTTLE = 250;
// How long a vanished invite waits for the huddle to go live (answered
// elsewhere, e.g. from another device) before it counts as missed.
const HUDDLE_ANSWER_GRACE = 3000;

const huddle = {
    reported: "",
    live: false,
    startedAt: 0,
    channel: "",
    timer: 0,
    scannedAt: 0,
    clock: 0,
    targets: [],
    invite: null,
    inviteAction: "",
    inviteSeq: 0,
    // Live in a huddle when the invite came: only a new huddle answers it.
    liveAtInvite: false,
    gone: 0
};

const huddleClockText = () => {
    const s = Math.max(0, Math.floor((Date.now() - huddle.startedAt) / 1000));
    const two = n => String(n).padStart(2, "0");
    const h = Math.floor(s / 3600);
    return (h > 0 ? `${h}:${two(Math.floor(s / 60) % 60)}` : two(Math.floor(s / 60))) + `:${two(s % 60)}`;
};

// The clock in the bar's header and the huddle window's title bar, before
// their buttons.
const tickHuddleClock = () => {
    const text = huddleClockText();
    for (const header of huddleFindAll(HUDDLE.clock)) {
        let el = header.querySelector(".isla-huddle-time");
        if (!el) {
            el = header.ownerDocument.createElement("span");
            el.className = "isla-huddle-time";
            header.prepend(el);
        }
        if (el.textContent !== text)
            el.textContent = text;
    }
};

const stopHuddleClock = () => {
    clearInterval(huddle.clock);
    huddle.clock = 0;
    for (const el of huddleFindAll(".isla-huddle-time"))
        el.remove();
};

const reportHuddle = () => {
    if (!huddleIsLive()) {
        if (huddle.live)
            console.log("isla:huddle:end");
        huddle.live = false;
        huddle.reported = "";
        stopHuddleClock();
        return;
    }
    if (!huddle.live) {
        huddle.live = true;
        huddle.startedAt = Date.now();
        huddle.clock = setInterval(tickHuddleClock, 1000);
    }
    const now = huddleState(huddle.channel);
    huddle.channel = now.channel;
    const json = JSON.stringify(now);
    if (json !== huddle.reported) {
        huddle.reported = json;
        console.log(`isla:huddle:${json}`);
    }
    tickHuddleClock();
};

const inviteGone = why => {
    clearTimeout(huddle.gone);
    huddle.gone = 0;
    console.log(`isla:huddle:invite-gone:${why}`);
};

const answeredByLive = () => huddle.live && !huddle.liveAtInvite;

// A new invite on screen: reported, and its answer not known yet.
function inviteCame(el) {
    if (huddle.gone)
        inviteGone("missed");
    huddle.invite = el;
    huddle.inviteAction = "";
    huddle.liveAtInvite = huddle.live;
    huddle.inviteSeq += 1;
    const report = JSON.stringify(huddleInviteOf(el, "invite-" + huddle.inviteSeq));
    console.log("isla:huddle:invite:" + report);
}

// The invite left: answered or declined here, else answered if a huddle
// goes live within the grace period, else missed.
function inviteLeft() {
    huddle.invite = null;
    if (huddle.inviteAction !== "")
        inviteGone(huddle.inviteAction);
    else if (answeredByLive())
        inviteGone("answered");
    else
        huddle.gone = setTimeout(() => inviteGone(answeredByLive() ? "answered" : "missed"), HUDDLE_ANSWER_GRACE);
}

function reportInvite() {
    const el = huddleFind(HUDDLE.invite);
    if (el && el !== huddle.invite)
        inviteCame(el);
    else if (!el && huddle.invite)
        inviteLeft();
    else if (huddle.gone && answeredByLive())
        inviteGone("answered");
}

// Clicks on Slack's own Join and Decline count as the answer.
const noteInviteClick = event => {
    const target = event.target;
    if (!(target instanceof Element) || !huddle.invite)
        return;
    if (target.closest(HUDDLE.join))
        huddle.inviteAction = "answered";
    else if (target.closest(HUDDLE.decline))
        huddle.inviteAction = "declined";
};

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
    if (targets.length === huddle.targets.length && targets.every((el, i) => el === huddle.targets[i]))
        return;
    huddle.targets = targets;
    partObserver.disconnect();
    for (const el of targets)
        partObserver.observe(el, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ["class", "aria-label", "src"] });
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
    if (wait <= 0)
        scanHuddle();
    else if (!huddle.timer)
        huddle.timer = setTimeout(scanHuddle, wait);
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
    for (const doc of huddleDocs())
        doc.removeEventListener("click", noteInviteClick, true);
});

const pressHuddle = selector => {
    const el = huddleFind(selector);
    if (!el)
        return false;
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
        if (pressed)
            huddle.inviteAction = "answered";
        return pressed;
    },
    decline() {
        const pressed = pressHuddle(HUDDLE.decline);
        if (pressed)
            huddle.inviteAction = "declined";
        return pressed;
    }
};

scheduleHuddle();
