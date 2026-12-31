// Quick Look's key hints; Scroll and Pause show only when the loaded body supports them, Open when an app opens the file.
import QtQuick
import qs.apps.files.picker

Row {
    id: footer

    // How many entries the arrows walk through.
    required property int count
    // The arrows the host's layout moves with.
    required property var navKeys
    // Enter opens the file in its app (not a Drive file).
    required property bool opens
    // The loaded body (null while none): `scrollable`, `toggle` and `ready`.
    required property var bodyItem

    height: 46
    spacing: 16

    PickHint {
        anchors.verticalCenter: parent.verticalCenter
        keys: ["Space"] // i18n: not text
        label: qsTrId("files.quickLookFooter.close")
    }
    PickHint {
        anchors.verticalCenter: parent.verticalCenter
        visible: footer.count > 1
        keys: footer.navKeys
        label: qsTrId("files.quickLookFooter.previousNext")
    }
    PickHint {
        anchors.verticalCenter: parent.verticalCenter
        visible: footer.bodyItem !== null && footer.bodyItem.scrollable === true
        keys: ["Page Down"] // i18n: not text
        label: qsTrId("files.quickLookFooter.scroll")
    }
    PickHint {
        anchors.verticalCenter: parent.verticalCenter
        visible: footer.bodyItem !== null && footer.bodyItem.toggle !== undefined && footer.bodyItem.ready === true
        keys: ["K"]
        label: qsTrId("files.quickLookFooter.pause")
    }
    PickHint {
        anchors.verticalCenter: parent.verticalCenter
        visible: footer.opens
        keys: ["Enter"] // i18n: not text
        label: qsTrId("files.quickLookFooter.open")
    }
}
