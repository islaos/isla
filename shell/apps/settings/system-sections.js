// The sections of the Settings sidebar's System group, in order (sections.js reads them).
.pragma library

const items = [
    {
        id: "network",
        title: QT_TRID_NOOP("settings.sections.network"),
        glyph: "lan",
        control: "network",
        sub: QT_TRID_NOOP("settings.sections.wiredAndWiFiVpn"),
    },
    {
        id: "bluetooth",
        title: QT_TRID_NOOP("settings.sections.bluetooth"),
        control: "bluetooth",
        sub: QT_TRID_NOOP("settings.sections.pairAndConnectDevices"),
    },
    {
        id: "sound",
        title: QT_TRID_NOOP("settings.sections.sound"),
        glyph: "volumeHigh",
        control: "sound",
        sub: QT_TRID_NOOP("settings.sections.outputsInputsAndAppVolumes"),
    },
    {
        id: "camera",
        title: QT_TRID_NOOP("settings.sections.camera"),
        sub: QT_TRID_NOOP("settings.sections.theFloatingCameraItsShape"),
    },
    {
        id: "displays",
        title: QT_TRID_NOOP("settings.sections.displays"),
        glyph: "monitor",
        control: "display",
        sub: QT_TRID_NOOP("settings.sections.brightnessAndNightLight"),
    },
    {
        id: "mouse",
        title: QT_TRID_NOOP("settings.sections.mouse"),
        needs: "mouse",
        sub: QT_TRID_NOOP("settings.sections.sensitivityClicksAndHaptics"),
    },
    {
        id: "headset",
        title: QT_TRID_NOOP("settings.sections.headset"),
        glyph: "headphones",
        needs: "headset",
        sub: QT_TRID_NOOP("settings.sections.microphoneEqualizerAndPower"),
    },
    {
        id: "profiles",
        title: QT_TRID_NOOP("settings.sections.profiles"),
        glyph: "tune",
        needs: "profiles",
        sub: QT_TRID_NOOP("settings.sections.oneClickForMonitorsMouse"),
    },
    {
        id: "power",
        title: QT_TRID_NOOP("settings.sections.power"),
        control: "power",
        sub: QT_TRID_NOOP("settings.sections.powerModeKeepAwakeAnd"),
    },
    {
        id: "games",
        title: QT_TRID_NOOP("settings.sections.games"),
        glyph: "gamepad",
        sub: QT_TRID_NOOP("settings.sections.frameRatePacingAndThe"),
    },
    {
        id: "location",
        title: QT_TRID_NOOP("settings.sections.location"),
        glyph: "mapMarker",
        sub: QT_TRID_NOOP("settings.sections.forTheWeatherAndNight"),
    },
];
