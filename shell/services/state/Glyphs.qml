// Material Design glyphs shipped in every Nerd Font, as `Theme.glyph`.

import QtQuick

QtObject {
    readonly property string wifi: String.fromCodePoint(0xF05A9)
    readonly property string wifiOff: String.fromCodePoint(0xF05AA)
    // Wired: MDI `lan`, a line weight that sits with wifi, volume and
    // Bluetooth (`ethernet`, the solid jack, read as a filled block).
    readonly property string lan: String.fromCodePoint(0xF0317)
    readonly property string volumeHigh: String.fromCodePoint(0xF057E)
    readonly property string volumeMedium: String.fromCodePoint(0xF0580)
    readonly property string volumeLow: String.fromCodePoint(0xF057F)
    readonly property string volumeOff: String.fromCodePoint(0xF0581)
    readonly property string bluetooth: String.fromCodePoint(0xF00AF)
    readonly property string bluetoothConnected: String.fromCodePoint(0xF00B1)
    readonly property string bluetoothOff: String.fromCodePoint(0xF00B2)
    readonly property string search: String.fromCodePoint(0xF0349)
    readonly property string settings: String.fromCodePoint(0xF0493)
    readonly property string power: String.fromCodePoint(0xF0425)
    readonly property string enter: String.fromCodePoint(0xF0311)
    readonly property string tray: String.fromCodePoint(0xF01D8)
    readonly property string play: String.fromCodePoint(0xF040A)
    readonly property string pause: String.fromCodePoint(0xF03E4)
    readonly property string next: String.fromCodePoint(0xF04AD)
    readonly property string previous: String.fromCodePoint(0xF04AE)
    readonly property string music: String.fromCodePoint(0xF0387)
    readonly property string bell: String.fromCodePoint(0xF009A)
    readonly property string bellOff: String.fromCodePoint(0xF009B)
    readonly property string keepOpen: String.fromCodePoint(0xF0931)
    readonly property string keptOpen: String.fromCodePoint(0xF0403)
    readonly property string close: String.fromCodePoint(0xF0156)
    readonly property string clearAll: String.fromCodePoint(0xF039F)
    readonly property string whatsapp: String.fromCodePoint(0xF05A3)
    readonly property string slack: String.fromCodePoint(0xF04B1)
    readonly property string discord: String.fromCodePoint(0xF066F)
    // Font Awesome's paper plane in a circle (Material has no Telegram).
    readonly property string telegram: String.fromCodePoint(0xF2C6)
    readonly property string spotify: String.fromCodePoint(0xF04C7)
    // Material's play in a circle, YouTube Music's mark (Material has no
    // YouTube Music).
    readonly property string ytmusic: String.fromCodePoint(0xF040C)

    // A banner's reply (notifications/ReplyField).
    readonly property string reply: String.fromCodePoint(0xF045A)
    readonly property string send: String.fromCodePoint(0xF048A)

    // Menus: the shared ContextMenu's marks and the web apps' page menu.
    readonly property string check: String.fromCodePoint(0xF012C)
    readonly property string chevronRight: String.fromCodePoint(0xF0142)
    readonly property string back: String.fromCodePoint(0xF004D)
    readonly property string forward: String.fromCodePoint(0xF0054)
    readonly property string reload: String.fromCodePoint(0xF0450)
    readonly property string undo: String.fromCodePoint(0xF054C)
    readonly property string redo: String.fromCodePoint(0xF044E)
    readonly property string cut: String.fromCodePoint(0xF0190)
    readonly property string copy: String.fromCodePoint(0xF018F)
    readonly property string paste: String.fromCodePoint(0xF0192)
    readonly property string pastePlain: String.fromCodePoint(0xF0A38)
    readonly property string selectAll: String.fromCodePoint(0xF0486)
    readonly property string spelling: String.fromCodePoint(0xF04C6)
    readonly property string openInNew: String.fromCodePoint(0xF03CC)
    readonly property string link: String.fromCodePoint(0xF0339)
    readonly property string image: String.fromCodePoint(0xF02E9)
    readonly property string download: String.fromCodePoint(0xF01DA)

    // The screen share picker (share/SharePickerView).
    readonly property string checkBold: String.fromCodePoint(0xF0E1E)
    readonly property string monitor: String.fromCodePoint(0xF0379)
    readonly property string monitorShare: String.fromCodePoint(0xF1483)
    readonly property string selectionDrag: String.fromCodePoint(0xF0A6D)

    // Weather, keyed by Open-Meteo's WMO groups in Weather.qml.
    readonly property string sunny: String.fromCodePoint(0xF0599)
    readonly property string night: String.fromCodePoint(0xF0594)
    readonly property string partlyCloudy: String.fromCodePoint(0xF0595)
    readonly property string nightPartlyCloudy: String.fromCodePoint(0xF0F31)
    readonly property string cloudy: String.fromCodePoint(0xF0590)
    readonly property string fog: String.fromCodePoint(0xF0591)
    readonly property string rainy: String.fromCodePoint(0xF0597)
    readonly property string pouring: String.fromCodePoint(0xF0596)
    readonly property string snowy: String.fromCodePoint(0xF0598)
    readonly property string snowyRainy: String.fromCodePoint(0xF067F)
    readonly property string lightning: String.fromCodePoint(0xF0593)
    readonly property string lightningRainy: String.fromCodePoint(0xF067E)

    // The Control center (control/) and the Sound page.
    readonly property string tune: String.fromCodePoint(0xF062E)
    readonly property string translate: String.fromCodePoint(0xF05CA)
    readonly property string chevronLeft: String.fromCodePoint(0xF0141)
    readonly property string chevronDown: String.fromCodePoint(0xF0140)
    // Hide log on the NixOS card (Show log is chevronDown).
    readonly property string chevronUp: String.fromCodePoint(0xF0143)
    readonly property string bellOutline: String.fromCodePoint(0xF009C)
    readonly property string themeLightDark: String.fromCodePoint(0xF050E)
    readonly property string vpnOn: String.fromCodePoint(0xF0565)
    readonly property string vpnOff: String.fromCodePoint(0xF099C)
    readonly property string speaker: String.fromCodePoint(0xF04C3)
    readonly property string speakerWireless: String.fromCodePoint(0xF071F)
    readonly property string earbuds: String.fromCodePoint(0xF184F)
    readonly property string microphone: String.fromCodePoint(0xF036C)
    readonly property string microphoneOff: String.fromCodePoint(0xF036D)
    // The "In use" group: an app using a camera.
    readonly property string camera: String.fromCodePoint(0xF0100)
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
    readonly property string lock: String.fromCodePoint(0xF033E)
    readonly property string logout: String.fromCodePoint(0xF0343)
    readonly property string restart: String.fromCodePoint(0xF0709)
    readonly property string powerSleep: String.fromCodePoint(0xF0904)
    // The Bluetooth page (control/bluetooth): a device by its kind
    // (headphones and headsets are the earbuds, speakers the wireless one).
    readonly property string keyboard: String.fromCodePoint(0xF030C)
    readonly property string mouse: String.fromCodePoint(0xF037D)
    readonly property string controller: String.fromCodePoint(0xF0B83)
    readonly property string tablet: String.fromCodePoint(0xF04F7)
    readonly property string cellphone: String.fromCodePoint(0xF011C)
    readonly property string laptop: String.fromCodePoint(0xF0322)
    // The Display page (control/display), night light and brightness.
    readonly property string brightness: String.fromCodePoint(0xF00DF)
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
    // Wallpaper Engine's Workshop: Steam (its source, its page, Get in
    // Steam), and the subscribed items Isla never plays: a scene, a web
    // wallpaper, a program.
    readonly property string steam: String.fromCodePoint(0xF04D3)
    readonly property string cube: String.fromCodePoint(0xF01A7)
    readonly property string web: String.fromCodePoint(0xF059F)
    readonly property string program: String.fromCodePoint(0xF0614)
    // Lyrics (glances/lyrics): the microphone means the microphone.
    readonly property string formatQuoteOpen: String.fromCodePoint(0xF0757)
    // The System glance (glances/system): `chip` is System itself, the
    // rest its tiles and readings (its temperatures use `thermometer`,
    // above).
    readonly property string chip: String.fromCodePoint(0xF061A)
    readonly property string cpu: String.fromCodePoint(0xF0EE0)
    readonly property string gpu: String.fromCodePoint(0xF08AE)
    readonly property string memory: String.fromCodePoint(0xF035B)
    readonly property string harddisk: String.fromCodePoint(0xF02CA)
    readonly property string swapVertical: String.fromCodePoint(0xF04E2)
    readonly property string arrowDown: String.fromCodePoint(0xF0045)
    readonly property string arrowUp: String.fromCodePoint(0xF005D)
    // The launcher's modes (launcher/): clipboard items, the calculator,
    // emoji. HANDOFF's `delete` is `deleteOutline`: `delete` is a
    // JavaScript keyword.
    readonly property string clipboard: String.fromCodePoint(0xF014D)
    readonly property string text: String.fromCodePoint(0xF09ED)
    readonly property string deleteOutline: String.fromCodePoint(0xF09E7)
    readonly property string calculator: String.fromCodePoint(0xF00EC)
    readonly property string emoticon: String.fromCodePoint(0xF01F2)
    // The Settings app (apps/settings/): its Location section.
    readonly property string mapMarker: String.fromCodePoint(0xF034E)
    // Island settings, the Settings app's section for the island itself
    // (the cog, `settings`, is Settings, the app).
    readonly property string island: String.fromCodePoint(0xF104F)
    // Tailscale (glances/tailscale): `vpn`, apart from NordVPN's shields.
    readonly property string vpn: String.fromCodePoint(0xF0582)
    // The NixOS switch (glances/nixos): `nix` names it, `sync` runs.
    readonly property string nix: String.fromCodePoint(0xF1105)
    readonly property string sync: String.fromCodePoint(0xF04E6)
    // The screen tools (services/tools): the color picker and text from
    // a region.
    readonly property string eyedropper: String.fromCodePoint(0xF020A)
    readonly property string textRecognition: String.fromCodePoint(0xF113D)
    // The polkit dialog (polkit/): an app asks for administrator rights.
    readonly property string shieldLock: String.fromCodePoint(0xF099D)
    // Focus (services/focus): the block of sites and apps, and its
    // Settings page's Add and the Unlock wait's timer.
    readonly property string focus: String.fromCodePoint(0xF04FE)
    readonly property string plus: String.fromCodePoint(0xF0415)
    readonly property string pin: String.fromCodePoint(0xF0403)
    readonly property string pinOff: String.fromCodePoint(0xF0404)
    readonly property string timerSand: String.fromCodePoint(0xF051F)
    // Annotate's toolbar (annotate/toolbar): its tools and Freeze the
    // screen.
    readonly property string pen: String.fromCodePoint(0xF03EA)
    readonly property string marker: String.fromCodePoint(0xF0652)
    readonly property string arrowTopRight: String.fromCodePoint(0xF005C)
    readonly property string rectangleOutline: String.fromCodePoint(0xF0E5F)
    readonly property string formatText: String.fromCodePoint(0xF0284)
    readonly property string eraser: String.fromCodePoint(0xF01FE)
    readonly property string snowflake: String.fromCodePoint(0xF0717)
    // Annotate's Pixelate and Crop.
    readonly property string pixelate: String.fromCodePoint(0xF00B5)
    readonly property string crop: String.fromCodePoint(0xF019E)
    // Capture (capture/): the bar's name, a window to shoot, Delay and
    // Show the pointer. Its other targets are `selectionDrag` (an area or
    // region) and `monitor`.
    readonly property string capture: String.fromCodePoint(0xF0E51)
    readonly property string window: String.fromCodePoint(0xF0614)
    readonly property string timer: String.fromCodePoint(0xF051B)
    readonly property string pointer: String.fromCodePoint(0xF01BF)
    // Capture's "System audio and mic": the speaker and the microphone
    // side by side (MDI has no single glyph for both).
    readonly property string speakerMic: String.fromCodePoint(0xF057E, 0xF036C)
    // The workspace overview (overview/).
    readonly property string grid: String.fromCodePoint(0xF0570)
    // The screen recorder (glances/recorder): `recordCircle` names it,
    // `stop` ends a recording, and `folder` (Isla Files) shows the file.
    // The scratchpad (glances/notes): `noteText`.
    readonly property string recordCircle: String.fromCodePoint(0xF0EC3)
    readonly property string stop: String.fromCodePoint(0xF04DB)
    readonly property string folder: String.fromCodePoint(0xF024B)
    readonly property string noteText: String.fromCodePoint(0xF11D7)
    // A list's sort control (Spotify: Recently added, Your order, A to Z).
    readonly property string sort: String.fromCodePoint(0xF04BA)
    // Features (guide/, services/guide): the guide itself, and the
    // features whose own views name them with no Glyphs.qml key yet: the
    // calendar (CalGlyph's calToday), joining a meeting, the window
    // switcher, Lock and idle, the panel, the Timer and Agents glances,
    // the glance keys, a bubble, quick actions, edit mode's reordering,
    // Pin expanded pill, the interface size and demo mode (its OSD's).
    readonly property string compassOutline: String.fromCodePoint(0xF018C)
    readonly property string calendarToday: String.fromCodePoint(0xF00F6)
    readonly property string video: String.fromCodePoint(0xF0567)
    readonly property string windowSwitch: String.fromCodePoint(0xF08C1)
    readonly property string lockClock: String.fromCodePoint(0xF097F)
    readonly property string dashboard: String.fromCodePoint(0xF0A1D)
    readonly property string timerGlance: String.fromCodePoint(0xF13AB)
    readonly property string robot: String.fromCodePoint(0xF06A9)
    readonly property string carousel: String.fromCodePoint(0xF1486)
    readonly property string popOut: String.fromCodePoint(0xF0E59)
    readonly property string dotsCircle: String.fromCodePoint(0xF0B8D)
    readonly property string reorder: String.fromCodePoint(0xF12F0)
    readonly property string dockTop: String.fromCodePoint(0xF1513)
    readonly property string magnifyPlus: String.fromCodePoint(0xF06ED)
    readonly property string incognito: String.fromCodePoint(0xF05F9)
    // Isla Viewer (apps/viewer): zoom at the pointer (magnifyPlus stays
    // Interface size's), Loop and Move to Trash.
    readonly property string zoomIn: String.fromCodePoint(0xF0A63)
    readonly property string zoomOut: String.fromCodePoint(0xF0A62)
    readonly property string repeat: String.fromCodePoint(0xF0456)
    readonly property string trashCanOutline: String.fromCodePoint(0xF0A7A)
    // Mail (apps/mail): the app, its Home button, banners and settings
    // section (nf-md-email).
    readonly property string mail: String.fromCodePoint(0xF01EE)
}
