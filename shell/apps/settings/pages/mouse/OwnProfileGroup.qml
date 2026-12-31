// The warning while the mouse's own profile holds DPI and report rate, with the way to take them over.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.state

Group {
    id: group

    required property var device
    property bool focused: false
    readonly property int stops: shown ? 1 : 0

    signal taken

    function activate() {
        device.set("onboardProfile", false);
        taken();
    }

    ring: Theme.warning

    InfoRow {
        glyph: Theme.glyph.memory
        glyphColor: Theme.warning
        title: qsTrId("settings.mousePage.ownProfileInCharge")
        sub: qsTrId("settings.mousePage.cannotChangeHere")
        wraps: true
        wrapsSub: true

        PillButton {
            text: qsTrId("settings.mousePage.controlFromIsla")
            small: true
            primary: true
            focused: group.focused
            onClicked: group.activate()
        }
    }
}
