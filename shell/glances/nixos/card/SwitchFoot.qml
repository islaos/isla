// The NixOS card's foot row: Show log or Hide log and Copy log on the left, Cancel while it builds or Try again after a failure on the right.
import QtQuick
import qs.control.parts as Control
import qs.services.nixos
import qs.services.state

// Small quiet buttons (32, radius 16), 8 apart. The log buttons exist
// only for the island's own switch (a terminal's has its log there).
// Copy log copies the panel's text (the last 500 lines as shown) and says
// "Copied" for 1.5 s. Keys are the card's (CardKeys): `focusKey` rings
// the focused button.
Item {
    id: foot

    property bool hasLog: false
    property bool logOpen: false
    property string focusKey: ""
    property bool copied: false

    signal acted(string key)

    readonly property bool retry: NixSwitch.state === "failed" && NixSwitch.canSwitch

    implicitHeight: 32
    visible: hasLog || NixSwitch.cancellable || retry

    Row {
        spacing: 8

        Control.PillButton {
            small: true
            visible: foot.hasLog
            glyph: foot.logOpen ? Theme.glyph.chevronUp : Theme.glyph.chevronDown
            text: foot.logOpen ? qsTrId("glances.switchFoot.hideLog") : qsTrId("glances.switchFoot.showLog")
            focused: foot.focusKey === "log"
            onClicked: foot.acted("log")
        }
        Control.PillButton {
            small: true
            visible: foot.hasLog && foot.logOpen
            glyph: Theme.glyph.copy
            text: foot.copied ? qsTrId("glances.switchFoot.copied") : qsTrId("glances.switchFoot.copyLog")
            focused: foot.focusKey === "copy"
            onClicked: {
                foot.acted("copy");
                foot.copied = true;
                copiedTimer.restart();
            }
        }
    }

    Control.PillButton {
        anchors.right: parent.right
        small: true
        visible: NixSwitch.cancellable
        text: qsTrId("glances.switchFoot.cancel")
        focused: foot.focusKey === "cancel"
        onClicked: foot.acted("cancel")
    }
    Control.PillButton {
        anchors.right: parent.right
        small: true
        visible: foot.retry
        glyph: Theme.glyph.sync
        text: qsTrId("glances.switchFoot.tryAgain")
        focused: foot.focusKey === "retry"
        onClicked: foot.acted("retry")
    }

    Timer {
        id: copiedTimer

        interval: 1500
        onTriggered: foot.copied = false
    }
}
