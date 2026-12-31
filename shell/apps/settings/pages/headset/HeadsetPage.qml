// The Settings app's Headset: the Logitech headset found, its state and battery.
import QtQuick
import qs.apps.settings.pages.devices
import qs.control
import qs.services.peripherals
import qs.services.state

ControlPage {
    id: page

    DeviceHead {
        shown: page.shown
        delay: 40
        device: Peripherals.headset
        glyph: Theme.glyph.headphones
    }
}
