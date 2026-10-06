pragma Singleton

// The call live activity: SlackCalls' huddle and invite as one model, the ended note, and where a ring lands.
import QtQuick
import Quickshell
import qs.apps.slack
import qs.glances.call.parts
import qs.services.desktop
import qs.services.island

// Slack huddles are the only call source (the WhatsApp page reports no
// calls). `state` is "live" while a huddle runs, "ended" for the 2.6 s
// note after it (SPEC 2.4), else "". An incoming invite rings on the
// focused island: a temporary glance "ring" when it is passive, else an
// ear with `ring: true`, both kept until the invite is answered or gone.
// When a call starts the focused island, if passive, jumps to it.
Singleton {
    id: root

    readonly property var huddle: SlackCalls.huddle
    readonly property var invite: SlackCalls.invite
    // The last live huddle, kept for the ended note.
    property var last: null
    property bool noting: false
    property int endedMin: 0
    readonly property string state: huddle !== null ? "live" : noting ? "ended" : ""

    readonly property var call: huddle ?? last
    readonly property string appName: "Slack"
    readonly property string icon: AppIcons.lookup(["slack"])
    readonly property var people: call ? call.people : []
    readonly property string where: call ? channelOf(call.channel) : ""
    // The row's title and the card's head.
    readonly property string title: where !== "" ? "Huddle " + where : names(people.filter(p => !p.me))
    readonly property string heading: where !== "" ? "Huddle in " + where : title
    readonly property bool muted: huddle ? huddle.muted : false
    readonly property bool video: huddle ? huddle.video : false
    readonly property bool sharing: huddle ? huddle.sharing : false
    readonly property bool speaking: people.some(p => p.speaking && !p.me)
    readonly property string elapsed: huddle ? LiveStyle.clockText((LiveStyle.now - huddle.startedAt) / 1000) : ""

    readonly property string caller: invite ? invite.from.name : ""
    readonly property string inviteWhere: invite ? (invite.channel !== "" ? "Huddle in " + channelOf(invite.channel) : "Huddle in Slack") : ""

    function channelOf(channel: string): string {
        return channel === "" ? "" : channel.startsWith("#") ? channel : "#" + channel;
    }

    // "Carla, Diego and Elisa".
    function names(list): string {
        const n = list.map(p => p.name.trim().split(/\s+/)[0]);
        return n.length < 2 ? n.join("") : n.slice(0, -1).join(", ") + " and " + n[n.length - 1];
    }

    function passive(deck): bool {
        return deck !== null && !deck.busy && !deck.gesture;
    }

    function ringEntry() {
        return {
            key: "ring",
            id: "ring",
            kind: "temp",
            data: null
        };
    }

    // Rings on the focused island.
    function ring() {
        const d = Decks.focused();
        if (!d)
            return;
        d.say("Call from " + caller);
        if (passive(d)) {
            d.temps.arrive(ringEntry());
            return;
        }
        d.bubbles.ear({
            key: "ring",
            glyph: LiveStyle.phone,
            icon: icon,
            title: caller,
            ring: true,
            open: () => d.open(ringEntry())
        });
    }

    // Stops ringing everywhere: the temp, the ear and an open ring card.
    function unring() {
        for (const d of Decks.all) {
            d.temps.dismiss("ring");
            d.bubbles.dropEar("ring");
            if (d.openKey === "ring")
                d.close("call");
        }
    }

    // A call started: the focused island shows it at once.
    function focusCall() {
        const d = Decks.focused();
        if (!passive(d) || d.bubbles.names.includes("call"))
            return;
        // Not mirrored to the other monitors under the sync setting.
        if ("localMove" in d)
            d.localMove = true;
        d.jumpTo("call");
    }

    onInviteChanged: {
        if (invite !== null)
            ring();
        else
            unring();
    }
    onHuddleChanged: {
        if (huddle !== null) {
            const fresh = last === null || noting;
            // A call within the last one's note: the note timer must not
            // drop this one's `last` (its own end would show no note).
            noting = false;
            note.stop();
            last = huddle;
            if (fresh)
                Qt.callLater(focusCall);
        } else if (last !== null) {
            endedMin = Math.max(1, Math.round((Date.now() - last.startedAt) / 60000));
            noting = true;
            note.restart();
            for (const d of Decks.all)
                if (d.openKey === "call")
                    d.close("call");
        }
    }

    Timer {
        id: note

        interval: 2600
        onTriggered: {
            root.noting = false;
            root.last = null;
        }
    }
}
