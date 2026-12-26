// The settings IslaState keeps across restarts, with their defaults (state.json's keys).

import Quickshell.Io

JsonAdapter {
    property bool reserve: false
    property bool dnd: false
    // The island (gestures SPEC section 8): ms without a touch before the
    // rest return (0 never), what hovering does ("none" or "expand"), the
    // expanded Home's modules in order, whether it is pinned, the
    // workspaces on the resting pill (and only their number), the 3 s
    // track peek, glances per monitor or synced, the glances' order
    // (IslaState.glanceOrder adds the glances it lacks), the static
    // glances shown in the pill (the rest are on Home only; the old
    // `glanceHidden` key is ignored, so everyone starts slim), and
    // reduced motion.
    property int idleDelay: 8000
    property string hover: "none"
    property var expandWith: ["date", "clock", "weather"]
    property bool pinned: false
    property bool workspaces: false
    property bool wsNumber: false
    property bool trackPeek: true
    // Off, the pill names nothing that plays: no title, artist, artwork or lyrics.
    property bool showPlaying: true
    // Isla's own Spotify app (Island settings): off, it neither polls nor shows.
    property bool spotifyEnabled: true
    // Apps turned off in Settings, Apps (Spotify's is the switch above).
    property var appsOff: []
    // Web apps kept as their sites draw them (Slack's is slackRestyle).
    property var appsOriginal: []
    property string sync: "monitor"
    property var glanceOrder: []
    property var glancePill: []
    // The hub's own choices (its right-click menus): an app by name, true pinned to the hub
    // and false unpinned (the app's own `inHub` otherwise), and the glances hidden from its grid.
    property var hubApps: ({})
    property var hubGlancesHidden: []
    // Home's widgets, {version, widgets: [{id, size, x, y}]}; null until the first edit.
    property var hubLayout: null
    property bool reducedMotion: false
    // Demo mode (Demo, never saved itself) hides the playing song too.
    property bool demoHidesMusic: false
    // Appearance (Island settings): "auto" follows the system's light or
    // dark mode, "light" and "dark" force one; the theme used in each mode
    // (a built-in id or "file:<name>", ThemeRegistry).
    property string appearance: "auto"
    // The shell's language (services/i18n): "system" or a catalog's code.
    property string language: "system"
    property string lightTheme: "light"
    property string darkTheme: "dark"
    // Sizes (Island settings, Size): the whole island's scale
    // (Super+Alt+= / - / 0), the text on top of it, and how much larger
    // notifications open than the rest.
    property real uiScale: 1
    property real textScale: 1
    property real noticeScale: 1.2
    property bool whatsappFolded: false
    property bool whatsappRunning: false
    property bool slackRunning: false
    property bool slackFolded: false
    property bool slackPillCount: true
    property bool slackChannelBanners: true
    property bool slackRestyle: true
    property real slackZoom: 1.4
    property real whatsappZoom: 1
    property bool discordRunning: false
    property real discordZoom: 1
    property bool telegramRunning: false
    property real telegramZoom: 1
    property bool ytmusicRunning: false
    property real ytmusicZoom: 1
    property string filesView: "list"
    property string filesSort: "name"
    property bool filesSortDesc: false
    property bool filesHidden: false
    // The calendar (calendar-final SPEC 7): GOA account ids on in Isla,
    // whether that choice was ever made, the default account, accounts
    // hidden by their eye toggle, calendars shown or hidden over Google's
    // own checkbox ({id: bool}), colour overrides ({id: "#rrggbb"}) and
    // account marks ({id: {label, glyph}}).
    property var calendarAccounts: []
    property bool calendarSetUp: false
    property string calendarDefault: ""
    property var calendarHidden: []
    property var calendarShown: ({})
    property var calendarColors: ({})
    property var calendarLabels: ({})
    // Mail: which new messages show a banner ({mode: "off" | "rules" |
    // "all", rules: [{category, from, query}]}, docs/mail/README.md; only Primary
    // by default) and the account the app shows (a GOA id, "" the first).
    property var mailNotify: ({
            mode: "rules",
            rules: [
                {
                    category: "primary",
                    from: "",
                    query: ""
                }
            ]
        })
    property string mailAccount: ""
    // The VPN (NordVPN and Pritunl): active provider ("nordvpn" or
    // "pritunl"), NordVPN country for "Turn on" and recent countries, and
    // preferred Pritunl profile id.
    property string vpnProvider: ""
    property string vpnCountry: ""
    property var vpnRecent: []
    property string vpnPritunlProfile: ""
    // Keep awake's last duration in minutes (0: until turned off), and
    // what Game mode changed ({dnd, values: the Hyprland options}), null
    // while it is off; a start that finds it puts it back.
    property int keepAwakeFor: 60
    property var gameRestore: null
    // The palette Isla writes (modules.isla.palette.enable,
    // services/palette): the system's light or dark mode, where the colors
    // come from ("wallpaper", "builtin", "custom"), the built-in palette
    // picked, matugen's scheme
    // ("tonal-spot", "vibrant", "monochrome") and image, and the apps it
    // recolors ({id: bool}; a missing id takes ThemePalette's default).
    property string paletteMode: "light"
    property string paletteSource: "builtin"
    property string paletteBuiltin: "adw"
    property string paletteScheme: "tonal-spot"
    property string paletteImage: ""
    property var paletteTargets: ({})
    // The wallpaper Isla draws (modules.isla.wallpaper.enable,
    // services/wallpaper): the folder it picks from ("" for
    // ~/Pictures/wallpapers) and the still of each output ({name: path}:
    // the image, or a moving wallpaper's poster), the moving wallpaper of
    // each output ({name: {kind: "shader" or "video", source:
    // "shader:<name>" or a video's path, poster}}, docs/wallpaper/README.md),
    // whether windows in front of it pause it, the shaders' frame rate (24,
    // 30, 60 or "display") and speed (1, 2, 4 or 8 times their own pace),
    // and the videos' decoder ("auto", "gpu", "cpu") and their cap at 30 fps.
    property string wallpaperDir: ""
    property var wallpapers: ({})
    property var wallpaperMotion: ({})
    property bool wallpaperPauseBehindWindows: true
    property var wallpaperShaderRate: 30
    property real wallpaperShaderSpeed: 1
    property string wallpaperVideoDecoder: "auto"
    property bool wallpaperVideoCap: false
    // The Settings app: the keyboard layouts' order over Nix's
    // (services/keyboard/Layouts, "" for Nix's own), and the clipboard
    // history on and password manager copies skipped (both read by
    // modules/clip-store.sh from this file).
    property string kbLayouts: ""
    property string kbVariants: ""
    property bool clipHistory: true
    property bool clipSkipSecrets: true
    // The resting pill's in-use dots (microphone, camera, screen share);
    // the Settings app's "Show in-use dots on the pill" switch.
    property bool inUseDots: true
    // The audio the record keys record with (services/recorder/Recorder):
    // "none", "mic", "system" or "both"; a choice in the launcher keeps it.
    property string recordAudio: "system"
    // Capture (services/capture): the seconds it waits before a shot or a
    // recording (0, 3 or 10), the pointer in screenshots and in
    // recordings, and where each goes (services/capture/folders.js keys).
    property int captureDelay: 0
    property bool capturePointer: false
    property bool recordPointer: true
    property string captureFolder: "screenshots"
    property string recordFolder: "isla"
    // The floating camera (services/camera/camera.js: its keys, defaults
    // and limits); empty until the first change.
    property var camera: ({})
    // The day of the last look at Features (services/guide/Guide,
    // "YYYY-MM-DD"): what landed after it is new. "" before the first.
    property string guideSeen: ""
}
