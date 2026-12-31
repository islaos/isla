// The Displays section's last row: "Changes apply for this session", the seconds before an unkept change goes back, and Keep.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.monitors
import qs.services.state

// While a change waits (MonitorConfig.pending) the seconds left show as
// "12 s" in tabular digits, the number in a 2 ch box, and Keep is primary;
// otherwise Keep rests faded. A change Hyprland refused says so in the
// danger colour.
InfoRow {
    id: row

    property bool focused: false

    title: qsTrId("control.keepRow.changesApplyForThisSession")
    sub: MonitorConfig.error !== "" ? MonitorConfig.error : MonitorConfig.pending ? qsTrId("control.keepRow.theyGoBackOnTheir") : qsTrId("control.keepRow.hyprlandsOwnRulesComeBack")
    subColor: MonitorConfig.error !== "" ? Theme.danger : Theme.inkDim

    Row {
        spacing: 8

        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: MonitorConfig.pending

            Text {
                width: digits.advanceWidth
                horizontalAlignment: Text.AlignRight
                text: MonitorConfig.left
                font: digits.font
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            Text {
                text: " s" // i18n: not text
                font: digits.font
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        PillButton {
            anchors.verticalCenter: parent.verticalCenter
            small: true
            primary: MonitorConfig.pending
            available: MonitorConfig.pending && !MonitorConfig.busy
            //: Button: keep the new monitor settings
            text: qsTrId("control.keepRow.keep")
            focused: row.focused
            onClicked: MonitorConfig.keep()
        }
    }

    TextMetrics {
        id: digits

        text: "00"
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
    }
}
