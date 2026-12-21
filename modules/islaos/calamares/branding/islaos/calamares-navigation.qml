// The bottom bar: Back as a quiet pill, Next as the accent pill, Cancel on the left.
import io.calamares.core 1.0
import io.calamares.ui 1.0
import QtQuick 2.15

Rectangle {
    id: bar
    color: "#000000"
    implicitHeight: 68

    component Pill: Rectangle {
        id: pill
        property alias label: caption.text
        property bool primary: false
        property bool enabledNow: true
        signal pressed()
        height: 40; width: Math.max(96, caption.implicitWidth + 40); radius: 20
        opacity: enabledNow ? 1 : 0.4
        color: primary ? "#49a2fe" : (area.containsMouse && enabledNow ? "#363636" : "#2b2b2b")
        Text {
            id: caption
            anchors.centerIn: parent
            color: pill.primary ? "#000000" : "#ffffff"
            font { pixelSize: 14; bold: pill.primary }
        }
        MouseArea {
            id: area
            anchors.fill: parent; hoverEnabled: true
            enabled: pill.enabledNow
            onClicked: pill.pressed()
        }
    }

    Pill {
        anchors { left: parent.left; leftMargin: 28; verticalCenter: parent.verticalCenter }
        visible: ViewManager.quitVisible
        label: ViewManager.quitLabel.replace("&", "")
        enabledNow: ViewManager.quitEnabled
        onPressed: ViewManager.quit()
    }
    Row {
        anchors { right: parent.right; rightMargin: 28; verticalCenter: parent.verticalCenter }
        spacing: 8
        Pill {
            visible: ViewManager.backVisible
            label: ViewManager.backLabel.replace("&", "")
            enabledNow: ViewManager.backEnabled
            onPressed: ViewManager.back()
        }
        Pill {
            visible: ViewManager.nextVisible
            primary: true
            label: ViewManager.nextLabel.replace("&", "")
            enabledNow: ViewManager.nextEnabled
            onPressed: ViewManager.next()
        }
    }
}
