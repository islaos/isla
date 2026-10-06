// Incoming huddle activity: a 440 wide ringing banner with Decline and Join, tucking into a 32 tall ringing pill.
import QtQuick
import qs.apps.slack
import qs.apps.slack.calls
import qs.pill
import qs.services.state

// Someone calls you into a Slack huddle while the Slack view is not on
// screen: the pill swells into a 440 x 76 activity (radius 30) with the
// caller's picture in pulsing green rings, the name, "Huddle in
// #channel", and round Decline (red) and Join (green) buttons that press
// Slack's own. After 6 s unanswered, or as soon as the pointer leaves it
// after a hover, it tucks into a 32 tall ringing pill (radius 16, at
// least 340 wide). Priority 92: over banners (90), under app views (95)
// and the launcher (100). It leaves when Slack drops the invite
// ("isla:huddle:invite-gone"); on Join the pill's huddle slot takes over.
Activity {
    id: view

    // Output this island is on: invites ring on the primary one only.
    required property string screenName
    // The last invite, kept while the activity fades out.
    property var inv: null
    property bool compact: false
    // Pixels the island body is pushed sideways: the arrival wobble
    // (IslaWindow adds it to the body's x).
    property real wobble: 0

    readonly property var invite: SlackCalls.invite
    readonly property string caller: inv === null ? "" : inv.from.name
    readonly property string channel: inv === null || inv.channel === "" ? "" : (inv.channel.startsWith("#") ? inv.channel : "#" + inv.channel)

    // The ringing pill uses the tuck springs (IslaWindow.growing).
    name: compact ? "huddle-ring" : "huddle-invite"
    priority: 92
    wanted: invite !== null && screenName === IslaState.primaryScreen && IslaState.slackScreen !== screenName
    radius: compact ? 16 : 30
    implicitWidth: compact ? Math.max(340, ring.implicitWidth) : 440
    implicitHeight: compact ? 32 : 76

    onInviteChanged: {
        if (invite === null)
            return;
        if (inv === null || invite.id !== inv.id || !shown)
            compact = false;
        inv = invite;
    }
    onShownChanged: {
        if (!shown) {
            tuck.stop();
            return;
        }
        if (!compact) {
            wobbling.restart();
            tuck.restart();
        }
    }

    // Unanswered for 6 s: tuck into the ringing pill.
    Timer {
        id: tuck

        interval: 6000
        onTriggered: view.compact = true
    }

    HoverHandler {
        enabled: view.shown
        onHoveredChanged: {
            if (hovered)
                tuck.stop();
            else if (view.shown)
                view.compact = true;
        }
    }

    // The body shakes once after the grow spring: 0, -5, 4, -2, 0 px.
    SequentialAnimation {
        id: wobbling

        PauseAnimation {
            duration: 320
        }
        NumberAnimation {
            target: view
            property: "wobble"
            to: -5
            duration: 104
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: view
            property: "wobble"
            to: 4
            duration: 130
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: view
            property: "wobble"
            to: -2
            duration: 130
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: view
            property: "wobble"
            to: 0
            duration: 156
            easing.type: Easing.OutCubic
        }
    }

    InviteBanner {
        anchors.fill: parent
        shown: view.shown && !view.compact
        person: view.inv === null ? null : view.inv.from
        caller: view.caller
        channel: view.channel
    }

    InviteRing {
        id: ring

        anchors.fill: parent
        shown: view.shown && view.compact
        person: view.inv === null ? null : view.inv.from
        caller: CallStyle.firstName(view.caller)
    }
}
