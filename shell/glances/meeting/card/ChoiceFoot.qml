// The choice's footer (mock .cl-foot, centred, gap 6): "Both: switch at 2:30 PM" and "Decide later", or Confirm and Back once one is kept.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.widgets
import "../../../services/i18n/fill.js" as Fill

// Nothing kept: two small buttons, the swap one on the fill and the ghost
// one. One kept: Confirm (accent, flex; "Confirm and reply No" when the
// dropped one is an invite) and Back (ghost), both 34 tall.
Item {
    id: foot

    property bool kept: false
    property bool dropInvite: false
    property string later

    signal both
    signal decideLater
    signal confirm
    signal back

    implicitHeight: kept ? 34 : 28

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: !foot.kept
        spacing: 6

        CalButton {
            size: "sm"
            glyph: CalGlyph.swap
            text: Fill.fill(qsTrId("glances.choiceFoot.bothSwitchAt"), [foot.later])
            onClicked: foot.both()
        }
        CalButton {
            size: "sm"
            look: "ghost"
            text: qsTrId("glances.choiceFoot.decideLater")
            onClicked: foot.decideLater()
        }
    }

    RowLayout {
        anchors.fill: parent
        visible: foot.kept
        spacing: 6

        CalButton {
            Layout.fillWidth: true
            size: "md"
            look: "accent"
            text: foot.dropInvite ? qsTrId("glances.choiceFoot.confirmAndReplyNo") : qsTrId("glances.choiceFoot.confirm")
            onClicked: foot.confirm()
        }
        CalButton {
            size: "md"
            look: "ghost"
            text: qsTrId("glances.choiceFoot.back")
            onClicked: foot.back()
        }
    }
}
