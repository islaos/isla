pragma ComponentBehavior: Bound

// What ends a profile's row: the relay while it applies, then a check and "Applied", else the Apply button.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

Item {
    id: end

    property bool on: false
    property bool applying: false
    property bool focused: false
    readonly property bool relaying: applying && !Theme.reducedMotion

    signal apply

    width: relaying ? relay.width : on ? done.width : button.width
    height: 32

    Loader {
        id: relay

        anchors.verticalCenter: parent.verticalCenter
        active: end.relaying
        sourceComponent: Relay {}
    }

    Row {
        id: done

        anchors.verticalCenter: parent.verticalCenter
        visible: end.on && !end.relaying
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: Theme.accent
            text: Theme.glyph.check
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTrId("settings.profilesPage.applied")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    PillButton {
        id: button

        visible: !end.on && !end.relaying
        small: true
        text: qsTrId("settings.profilesPage.apply")
        focused: end.focused
        onClicked: end.apply()
    }
}
