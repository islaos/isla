// The bottom bar: Cancel and Back as ghost buttons, Next and Install as the accent pill.
import io.calamares.core 1.0
import io.calamares.ui 1.0
import QtQuick 2.15

Rectangle {
    id: bar
    color: "#000000"
    implicitHeight: 68

    component Pill: Item {
        id: pill
        property alias label: caption.text
        property bool primary: false
        property bool live: true
        signal pressed()
        height: 40; width: Math.max(88, caption.implicitWidth + 40)
        activeFocusOnTab: live
        opacity: live ? 1 : 0.4
        scale: area.pressed && live ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        Keys.onReturnPressed: if (live) pressed()
        Keys.onSpacePressed: if (live) pressed()
        Rectangle {
            anchors.fill: parent; radius: 20
            color: primary ? (area.containsMouse && live ? "#6bb4ff" : "#49a2fe")
                           : (area.containsMouse && live ? "#1fffffff" : "transparent")
            Behavior on color { ColorAnimation { duration: 120 } }
        }
        Rectangle {
            anchors { fill: parent; margins: -3 }
            radius: 23; color: "transparent"; visible: pill.activeFocus
            border { width: 2; color: "#49a2fe" }
        }
        Text {
            id: caption
            anchors.centerIn: parent
            color: pill.primary ? "#000000" : "#ffffff"
            font { pixelSize: 14; bold: pill.primary }
        }
        MouseArea {
            id: area
            anchors.fill: parent; hoverEnabled: true
            enabled: pill.live
            onClicked: pill.pressed()
        }
    }

    Pill {
        anchors { left: parent.left; leftMargin: 24; verticalCenter: parent.verticalCenter }
        visible: !!ViewManager.quitVisible
        label: ViewManager.quitLabel.replace("&", "")
        live: ViewManager.quitEnabled !== false
        onPressed: ViewManager.quit()
    }
    Row {
        anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
        spacing: 8
        Pill {
            visible: ViewManager.backAndNextVisible === true
            label: ViewManager.backLabel.replace("&", "")
            live: ViewManager.backEnabled !== false
            onPressed: ViewManager.back()
        }
        Pill {
            visible: ViewManager.backAndNextVisible === true
            primary: true
            label: ViewManager.nextLabel.replace("&", "")
            live: !!ViewManager.nextEnabled
            onPressed: ViewManager.next()
        }
    }
}
