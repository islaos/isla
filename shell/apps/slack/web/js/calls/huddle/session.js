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
    // Nothing is added to Slack in its own look.
    if (window.__islaOriginal)
        return;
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
