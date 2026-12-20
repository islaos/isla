// A place row's tips: the drop label on an account, and what the connect row does.
import QtQuick
import qs.apps.files.cloud

Item {
    id: tips

    required property var desk
    required property var place
    required property Item rowItem
    property bool dropHot: false
    property bool hovered: false

    DeskTip {
        desk: tips.desk
        target: tips.rowItem
        shown: tips.place.kind === "cloud" && tips.dropHot
        label: true
        text: "Copy " + tips.desk.dnd.paths.length + (tips.desk.dnd.paths.length === 1 ? " file" : " files") + " once to " + tips.place.name
        dx: tips.rowItem.width
        dy: -18
    }
    DeskTip {
        desk: tips.desk
        target: tips.rowItem
        shown: tips.place.kind === "connect" && tips.hovered
        text: "Connect Google account\nOpens Google's sign in page in your browser. The account then shows up here as a place, and you can back up any folder from its right click menu."
        dx: tips.rowItem.width - 2
        dy: tips.rowItem.height + 6
    }
}
