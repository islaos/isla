// The way back to the profile in the mouse's memory, once Isla sets DPI and report rate.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.state

Group {
    id: group

    required property var device
    property bool focused: false
    readonly property int stops: shown ? 1 : 0

    function activate() {
        device.set("onboardProfile", true);
    }

    InfoRow {
        glyph: Theme.glyph.memory
        title: qsTrId("settings.mousePage.useTheMousesOwnProfile")
        sub: qsTrId("settings.mousePage.dpiAndRateGoBack")
        wraps: true
        wrapsSub: true

        PillButton {
            text: qsTrId("settings.mousePage.useIt")
            small: true
            focused: group.focused
            onClicked: group.activate()
        }
    }
}
