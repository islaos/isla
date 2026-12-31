// The Settings app's Headset: the Logitech headset found, then its microphone, equalizer and power.
import QtQuick
import qs.apps.settings.pages.devices
import qs.control
import qs.services.peripherals
import qs.services.state

ControlPage {
    id: page

    readonly property var headset: Peripherals.headset
    readonly property bool online: headset?.online ?? false

    sections: [on.section, mic.section, equalizer.presets, equalizer.bands, power.section]

    DeviceHead {
        shown: page.shown
        delay: 40
        device: page.headset
        glyph: Theme.glyph.headphones
    }

    ProfileOnRow {
        id: on

        view: page.view
        shown: page.shown
        delay: 60
    }

    // Away, the last values stay, dimmed and dead.
    Column {
        width: parent.width
        spacing: 12
        opacity: page.online ? 1 : 0.45
        enabled: page.online

        MicGroup {
            id: mic

            headset: page.headset
            keys: page.view.keys
            shown: page.shown
            delay: 80
        }

        EqGroup {
            id: equalizer

            headset: page.headset
            keys: page.view.keys
            shown: page.shown
            delay: 120
        }

        PowerGroup {
            id: power

            headset: page.headset
            keys: page.view.keys
            shown: page.shown
            delay: 160
        }
    }
}
