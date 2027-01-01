// The Keychron keyboard on the Keyboard page: its name, connection and battery, and the way to Keychron Launcher.
import QtQuick
import qs.apps.settings.parts
import qs.control.display
import qs.control.parts
import qs.control.parts.battery
import qs.services.peripherals
import qs.services.state

// Gone without such a keyboard. Keys, macros and lighting stay in Keychron
// Launcher (a host's web app, so its row shows only where it is installed).
Group {
    id: group

    required property var keys

    readonly property var keyboard: Peripherals.keyboard
    readonly property bool online: keyboard?.online ?? false
    readonly property bool known: (keyboard?.percent ?? -1) >= 0
    readonly property var launcher: IslaState.apps.find(a => a.desktopEntry === "webapp-keychron") ?? null
    readonly property var section: keys.group("keychron", keyboard && launcher ? 1 : 0, 1, () => openLauncher())

    function openLauncher() {
        SettingsApp.dismiss();
        launcher.openRequested("");
    }

    visible: keyboard !== null && progress > 0.001

    InfoRow {
        glyph: Theme.glyph.keyboard
        title: group.keyboard?.name ?? ""
        sub: group.online ? DeviceBattery.connectionLine(group.keyboard) : qsTrId("settings.deviceHead.asleep")

        BatteryMark {
            visible: group.known
            opacity: group.online ? 1 : 0.45
            level: Math.max(0, group.keyboard?.percent ?? 0) / 100
            charging: group.keyboard?.charging ?? false
        }
    }

    InfoRow {
        visible: group.launcher !== null
        indent: true
        wraps: true
        wrapsSub: true
        title: qsTrId("settings.keyboardPage.keysAndLighting")
        sub: qsTrId("settings.keyboardPage.inKeychronLauncher")

        PillButton {
            small: true
            text: qsTrId("settings.keyboardPage.openLauncher")
            focused: group.keys.indexIn("keychron") === 0
            onClicked: group.openLauncher()
        }
    }

    Hint {
        text: group.online && !group.known ? qsTrId("settings.keyboardPage.noBatteryHere") : ""
    }
}
