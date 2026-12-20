// huddle: invites.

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
