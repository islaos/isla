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
            return qsTrId("glances.focusCard.then15MinutesOpenCancel");
        if (mode === "on")
            return Words.blocked(Focus);
        if (mode === "paused")
            return qsTrId("glances.focusCard.blockedAgainAt").arg(Qt.formatTime(new Date(Focus.pausedUntil * 1000), "HH:mm")); // i18n: not text
        return card.nextLine();
    }

    function nextLine() {
        const now = Clock.now;
        const next = Words.nextStart(FocusConfig.schedule, now);
        if (!next)
            return qsTrId("glances.focusCard.noDaysOnInThe");
        const ahead = Words.daysAhead(next, now);
        const at = Qt.formatTime(next, "HH:mm"); // i18n: not text
        if (ahead === 0)
            return qsTrId("glances.focusCard.startsTodayAt").arg(at);
        if (ahead === 1)
            return qsTrId("glances.focusCard.startsTomorrowAt").arg(at);
        return qsTrId("glances.focusCard.startsAt").arg(I18n.locale.toString(next, "dddd")).arg(at); // i18n: not text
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
            text: card.mode === "unlocking" ? qsTrId("glances.focusCard.keepFocusing") : card.mode === "on" ? qsTrId("glances.focusCard.unlockFor15Minutes") : qsTrId("glances.focusCard.blockNow")
            onClicked: card.press()
        }
    }

    Section {
        shown: card.shown
        delay: 140

        Foot {
            glyph: Theme.glyph.settings
            text: Words.names(Focus) || qsTrId("glances.focusCard.chooseWhatToBlock")
            link: true
            onClicked: card.edit()
        }
    }
}
