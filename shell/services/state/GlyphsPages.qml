// Material Design glyphs for the settings pages: network, power, Bluetooth, display, appearance and wallpapers.

import QtQuick

GlyphsBase {
    // The "In use" group: an app using a camera.
    readonly property string camera: String.fromCodePoint(0xF0100)
    // The floating camera (camera/): no picture, its next shape, mirror.
    readonly property string cameraOff: String.fromCodePoint(0xF05DF)
    readonly property string shapes: String.fromCodePoint(0xF0832)
    readonly property string flipHorizontal: String.fromCodePoint(0xF10E7)
    readonly property string swapHorizontal: String.fromCodePoint(0xF04E1)
    // The Network page (control/network): signal by strength, the lock
    // variants for secured networks (a bare lock means locking the screen).
    readonly property string wifiStrength1: String.fromCodePoint(0xF091F)
    readonly property string wifiStrength2: String.fromCodePoint(0xF0922)
    readonly property string wifiStrength3: String.fromCodePoint(0xF0925)
    readonly property string wifiStrength4: String.fromCodePoint(0xF0928)
    readonly property string wifiStrength1Lock: String.fromCodePoint(0xF0921)
    readonly property string wifiStrength2Lock: String.fromCodePoint(0xF0924)
    readonly property string wifiStrength3Lock: String.fromCodePoint(0xF0927)
    readonly property string wifiStrength4Lock: String.fromCodePoint(0xF092A)
    readonly property string information: String.fromCodePoint(0xF02FD)
    readonly property string key: String.fromCodePoint(0xF0306)
    readonly property string eye: String.fromCodePoint(0xF0208)
    readonly property string eyeOff: String.fromCodePoint(0xF0209)
    readonly property string alert: String.fromCodePoint(0xF05D6)
    readonly property string appCog: String.fromCodePoint(0xF0675)
    // The Power page (control/power), its tiles and the session countdown.
    readonly property string powerSaver: String.fromCodePoint(0xF032A)
    readonly property string balanced: String.fromCodePoint(0xF05D1)
    readonly property string performance: String.fromCodePoint(0xF04C5)
    readonly property string coffee: String.fromCodePoint(0xF0176)
    readonly property string gamepad: String.fromCodePoint(0xF0297)
    readonly property string puzzle: String.fromCodePoint(0xF0431)
    readonly property string lock: String.fromCodePoint(0xF033E)
    readonly property string logout: String.fromCodePoint(0xF0343)
    readonly property string star: String.fromCodePoint(0xF04CE)
    readonly property string restart: String.fromCodePoint(0xF0709)
    readonly property string powerSleep: String.fromCodePoint(0xF0904)
    // Sleep as the mock draws it (the moon), for the session menus.
    readonly property string sleep: String.fromCodePoint(0xF04B2)
    // The Bluetooth page (control/bluetooth): a device by its kind
    // (headphones and headsets are the earbuds, speakers the wireless one).
    readonly property string keyboard: String.fromCodePoint(0xF030C)
    readonly property string mouse: String.fromCodePoint(0xF037D)
    readonly property string headphones: String.fromCodePoint(0xF02CE)
    // The Headset page: sidetone, and noise reduction.
    readonly property string earHearing: String.fromCodePoint(0xF07C5)
    readonly property string voiceOff: String.fromCodePoint(0xF0ED4)
    readonly property string controller: String.fromCodePoint(0xF0B83)
    readonly property string tablet: String.fromCodePoint(0xF04F7)
    readonly property string cellphone: String.fromCodePoint(0xF011C)
    readonly property string laptop: String.fromCodePoint(0xF0322)
    // The Display page (control/display), night light and brightness.
    readonly property string brightness: String.fromCodePoint(0xF00DF)
    readonly property string contrast: String.fromCodePoint(0xF0197)
    readonly property string sunThermometer: String.fromCodePoint(0xF18D7)
    readonly property string thermometer: String.fromCodePoint(0xF050F)
    readonly property string weatherSunset: String.fromCodePoint(0xF059A)
    readonly property string monitorOff: String.fromCodePoint(0xF0D90)
    // Appearance (appearance/): where the palette's colors come from.
    readonly property string palette: String.fromCodePoint(0xF03D8)
    // The Wallpaper page: a random wallpaper, and Browse Wallhaven; the
    // Wallhaven page's filters.
    readonly property string shuffle: String.fromCodePoint(0xF049D)
    readonly property string imageSearch: String.fromCodePoint(0xF0977)
    readonly property string filterVariant: String.fromCodePoint(0xF0236)
    // Moving wallpapers: a shader's badge, Match the display, Pause
    // behind windows; a video wallpaper's badge (`filmstrip`: `video` is a
    // video call), the videos' Decoder, and a video Isla cannot play.
    readonly property string motionPlay: String.fromCodePoint(0xF158F)
    readonly property string wave: String.fromCodePoint(0xF0F2E)
    readonly property string windowMaximize: String.fromCodePoint(0xF05AF)
    readonly property string filmstrip: String.fromCodePoint(0xF0230)
    readonly property string movieCog: String.fromCodePoint(0xF16F5)
    readonly property string fileAlert: String.fromCodePoint(0xF0A4C)
}
