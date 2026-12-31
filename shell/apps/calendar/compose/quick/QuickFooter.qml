// Quick add's foot: the keys (Enter Add, Tab More options, Esc Cancel), More options and Add.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.apps.calendar.view.kit as Kit
import "../glyphs.js" as G

Item {
    id: foot

    property bool ready: false

    signal more
    signal add

    implicitHeight: 38

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Kit.KeyHint {
            keys: ["Enter"] // i18n: not text
            text: qsTrId("calendar.quickFooter.add")
        }
        Kit.KeyHint {
            keys: ["Tab"] // i18n: not text
            text: qsTrId("calendar.quickFooter.moreOptions")
        }
        Kit.KeyHint {
            keys: ["Esc"] // i18n: not text
            text: qsTrId("calendar.quickFooter.cancel")
        }
    }
    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        PillButton {
            ghost: true
            small: true
            glyph: G.tune
            text: qsTrId("calendar.quickFooter.moreOptions")
            onClicked: foot.more()
        }
        PillButton {
            accent: true
            small: true
            text: qsTrId("calendar.quickFooter.add")
            opacity: foot.ready ? 1 : 0.45
            onClicked: foot.add()
        }
    }
}
