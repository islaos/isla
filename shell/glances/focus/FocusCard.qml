pragma ComponentBehavior: Bound

// The Focus card: the state and until when, Unlock with its 60 s wait and lines, Block now in a pause, and what is blocked, with a link to edit it.
import QtQuick
import qs.glances.focus.card
import qs.glances.parts
import qs.services.focus
import qs.services.i18n
import qs.services.state
import qs.services.system
import "words.js" as Words

// 420 wide (CardBody). Unlock starts FocusUnlock; the wait shows in
// place of the button, with Keep focusing (accent) to cancel it. Closing
// the card cancels the wait too: it has to be watched to the end. After
// it the block pauses for 15 minutes and the card counts that down.
CardBody {
    id: card

    readonly property string mode: Words.state(Focus, FocusUnlock)

    function sub() {
        if (mode === "unlocking")
            return qsTr("Then 15 minutes open. Cancel any time.");
        if (mode === "on")
            return Words.blocked(Focus);
        if (mode === "paused")
            return qsTr("Blocked again at %1").arg(Qt.formatTime(new Date(Focus.pausedUntil * 1000), "HH:mm")); // i18n: not text
        return card.nextLine();
    }

    function nextLine() {
        const now = Clock.now;
        const next = Words.nextStart(FocusConfig.schedule, now);
        if (!next)
            return qsTr("No days on in the schedule");
        const ahead = Words.daysAhead(next, now);
        const at = Qt.formatTime(next, "HH:mm"); // i18n: not text
        if (ahead === 0)
            return qsTr("Starts today at %1").arg(at);
        if (ahead === 1)
            return qsTr("Starts tomorrow at %1").arg(at);
        return qsTr("Starts %1 at %2").arg(I18n.locale.toString(next, "dddd")).arg(at); // i18n: not text
    }

    function press() {
        if (mode === "unlocking")
            FocusUnlock.cancel();
        else if (mode === "on")
            FocusUnlock.start();
        else if (mode === "paused")
            Focus.resume();
    }

    function edit() {
        SettingsApp.open(card.screenName, "focus");
    }

    onShownChanged: if (!shown)
        FocusUnlock.cancel()

    Section {
        shown: card.shown
        delay: 60

        CardHead {
            glyph: card.mode === "unlocking" ? Theme.glyph.timerSand : Theme.glyph.focus
            title: Words.title(Focus, FocusUnlock)
            sub: card.sub()
            back: card.fromPanel
            onFold: card.closeRequested()
        }
    }

    Section {
        shown: card.shown
        delay: 100
        visible: card.mode === "unlocking"

        UnlockWait {}
    }

    Section {
        shown: card.shown
        delay: 100
        visible: card.mode !== "off"

        PillButton {
            width: parent.width
            size: "pill"
            accent: card.mode !== "on"
            glyph: card.mode === "on" ? Theme.glyph.timerSand : card.mode === "paused" ? Theme.glyph.focus : ""
            text: card.mode === "unlocking" ? qsTr("Keep focusing") : card.mode === "on" ? qsTr("Unlock for 15 minutes") : qsTr("Block now")
            onClicked: card.press()
        }
    }

    Section {
        shown: card.shown
        delay: 140

        Foot {
            glyph: Theme.glyph.settings
            text: Words.names(Focus) || qsTr("Choose what to block")
            link: true
            onClicked: card.edit()
        }
    }
}
