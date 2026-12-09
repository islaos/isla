// Every Isla feature, once: its id, area, name, one line, glyph, keys, IPC calls, search words and the date it landed; the Features map, the Settings app's Features section and the launcher all read it.
.pragma library

// The areas in reading order, and the map's four columns of them
// (balanced so the tallest column fits a 1080 p monitor at 100%).
const AREAS = [
    { id: "apps", title: "Apps" },
    { id: "launcher", title: "Launcher" },
    { id: "screen", title: "Screen" },
    { id: "desktop", title: "Desktop" },
    { id: "system", title: "System" },
    { id: "session", title: "Session" },
    { id: "island", title: "Island" }
];
const COLUMNS = [["apps", "launcher", "session"], ["screen", "desktop"], ["system"], ["island"]];

// One entry. `keys` are written as Hyprland binds them ("SUPER SHIFT, D"),
// the first one shown; `ipc` the calls it answers to ("target function");
// `glyph` a Theme.glyph key; `added` the day it merged. Extras: `tile`,
// the Control center tile whose switch stands for it in the launcher;
// `launcher: false`, a feature the launcher lists as its own result (an
// app of IslaAppList, the recorder's live results, the launcher itself);
// `tool`, a screen tool that waits for the view it came from to leave the
// screen; `opens: false` with `hint`, a feature no list can open; `hint`
// alone, words shown instead of the keys.
function f(id, area, name, line, glyph, keys, ipc, words, added, extra) {
    return Object.assign({ id, area, name, line, glyph, keys, ipc, words, added }, extra ?? {});
}

const FEATURES = [
    f("files", "apps", "Isla Files", "Folders, the shelf, Quick Look and printing", "folder", ["SUPER, E"], ["isla toggleFiles", "isla openFiles", "isla openFilesAt", "isla closeFiles"], "file manager folders browse documents", "2026-10-05", { launcher: false }),
    f("spotify", "apps", "Spotify", "Your library, lyrics and Spotify Connect", "spotify", ["SUPER, S"], ["isla toggleSpotify", "isla openSpotify", "isla closeSpotify", "isla openSpotifyUri"], "music player songs playlists", "2026-10-05", { launcher: false }),
    f("calendar", "apps", "Calendar", "Your Google calendars, events and meetings", "calendarToday", ["SUPER SHIFT, C"], ["isla toggleCalendar", "isla openCalendar", "isla closeCalendar"], "events agenda schedule google", "2026-10-06", { launcher: false }),
    f("mail", "apps", "Mail", "Your Gmail: read, triage and reply", "mail", ["SUPER SHIFT, M"], ["isla toggleMail", "isla openMail", "isla closeMail"], "email gmail inbox messages reply", "2026-10-29", { launcher: false }),
    f("mail-notifications", "apps", "Mail notifications", "Which new mail shows a banner: off, by rules or all", "mail", [], [], "mail email gmail notifications banners rules primary", "2026-10-29"),
    f("meeting", "apps", "Join the meeting", "The meeting starting now, in the browser", "video", ["SUPER ALT, J"], ["isla joinMeeting"], "meet call video join", "2026-10-06"),
    f("whatsapp", "apps", "WhatsApp", "Your chats inside the island", "whatsapp", ["SUPER, W"], ["isla toggleWhatsApp", "isla openWhatsApp", "isla closeWhatsApp", "isla openWhatsAppUrl"], "chat messages", "2026-10-05", { launcher: false }),
    f("slack", "apps", "Slack", "Your workspaces inside the island", "slack", ["SUPER, A"], ["isla toggleSlack", "isla openSlack", "isla closeSlack", "isla openSlackUrl"], "chat messages work", "2026-10-05", { launcher: false }),
    f("discord", "apps", "Discord", "Servers and calls inside the island", "discord", ["SUPER, G"], ["isla toggleDiscord", "isla openDiscord", "isla closeDiscord", "isla openDiscordUrl"], "chat voice servers", "2026-10-23", { launcher: false }),
    f("telegram", "apps", "Telegram", "Your chats inside the island", "telegram", ["SUPER, T"], ["isla toggleTelegram", "isla openTelegram", "isla closeTelegram", "isla openTelegramUrl"], "chat messages", "2026-10-23", { launcher: false }),
    f("ytmusic", "apps", "YouTube Music", "Your music inside the island, never a video", "ytmusic", ["SUPER, Y"], ["isla-ytmusic toggle", "isla-ytmusic open", "isla-ytmusic close", "isla-ytmusic openUrl"], "music player songs playlists youtube", "2026-11-22", { launcher: false }),
    f("settings", "apps", "Settings", "Every setting, in one app", "settings", ["SUPER SHIFT, comma"], ["isla-settings toggle", "isla-settings open", "isla-settings close"], "preferences configuration options", "2026-10-24", { launcher: false }),
    f("viewer", "apps", "Isla Viewer", "Pictures and videos, from a screenshot's Open or any app", "image", [], ["isla-viewer open", "isla-viewer close", "isla-viewer next", "isla-viewer prev"], "viewer image picture photo video screenshot recording open", "2026-10-27", { opens: false, hint: "Opens a file" }),
    f("launcher", "launcher", "Launcher", "Search apps and settings: tap Super", "search", ["SUPER, Super_L"], ["isla superTap", "isla toggleLauncher", "isla openLauncher", "isla closeLauncher"], "search apps run open", "2026-10-05", { launcher: false }),
    f("calculator", "launcher", "Calculator", "Sums and conversions: type = first", "calculator", [], [], "math calc convert units sum qalc", "2026-10-24", { hint: "=" }),
    f("emoji", "launcher", "Emoji", "Search emoji and paste one: type : first", "emoticon", [], [], "emoji smiley emoticon", "2026-10-24", { hint: ":" }),
    f("clipboard", "launcher", "Clipboard history", "Your last 200 copies; Enter pastes", "clipboard", ["SUPER, V"], ["isla toggleClipboard"], "clipboard paste copies history", "2026-10-24"),
    f("capture", "screen", "Capture", "Screenshot, record, or a screen tool", "capture", [", Print", "SUPER SHIFT, S"], ["isla-capture open"], "capture screenshot screen shot snip print record recording grab", "2026-10-26", { tool: true }),
    f("shot-monitor", "screen", "Screenshot of the monitor", "The whole monitor at once, copied and saved", "monitor", ["SHIFT, Print"], ["isla-capture shot"], "screenshot screen shot monitor print", "2026-10-26", { tool: true }),
    f("shot-window", "screen", "Screenshot of the window", "The focused window at once, copied and saved", "window", ["ALT, Print"], [], "screenshot screen shot window print", "2026-10-26", { tool: true }),
    f("record-region", "screen", "Record a region", "Drag a region or click a window; the same key stops", "recordCircle", ["SUPER SHIFT, R"], ["isla-recorder toggle", "isla-recorder start", "isla-recorder stop"], "record recording screen video screencast capture region area window", "2026-10-24", { tool: true, launcher: false }),
    f("record-monitor", "screen", "Record the monitor", "The focused monitor; the same key stops", "recordCircle", ["SUPER ALT, R"], [], "record recording screen video screencast capture monitor record the screen", "2026-10-24", { tool: true, launcher: false }),
    f("annotate", "screen", "Annotate the screen", "Draw over the frozen screen, then copy", "pen", ["SUPER SHIFT, D"], ["isla-annotate toggle", "isla-annotate open"], "annotate draw pen highlighter screenshot markup", "2026-10-24", { tool: true }),
    f("color", "screen", "Pick a color", "Copies its hex, also rgb and hsl", "eyedropper", ["SUPER SHIFT, P"], ["isla-picker pick"], "color colour picker eyedropper pipette hex rgb hsl", "2026-10-24", { tool: true }),
    f("text", "screen", "Text from a region", "Copies the text it reads", "textRecognition", ["SUPER SHIFT, X"], ["isla-ocr grab"], "ocr text recognition read extract copy scan", "2026-10-24", { tool: true }),
    f("overview", "desktop", "Workspace overview", "Every workspace of every monitor at once", "grid", ["SUPER, grave"], ["isla-overview toggle", "isla-overview open", "isla-overview close"], "workspaces overview expose windows move", "2026-10-24"),
    f("switcher", "desktop", "Window switcher", "Windows by recency; release Alt to switch", "windowSwitch", ["ALT, Tab", "ALT SHIFT, Tab"], ["isla-switcher next", "isla-switcher prev"], "switcher alt tab windows recent", "2026-10-24"),
    f("wallpaper", "desktop", "Wallpaper and theme", "Pick images, shaders or videos", "image", ["SUPER SHIFT, W"], ["isla-wallpaper open", "isla-wallpaper set", "isla-wallpaper next", "isla-wallpaper previous", "isla-wallpaper random"], "wallpaper background theme images", "2026-10-24"),
    f("shaders", "desktop", "Shader wallpapers", "Moving wallpapers drawn on the GPU", "wave", [], ["isla-wallpaper shader", "isla-wallpaper pause", "isla-wallpaper play"], "wallpaper animated moving live shader", "2026-10-25"),
    f("videos", "desktop", "Video wallpapers", "Your videos as wallpapers, played in a sandbox", "filmstrip", [], ["isla-wallpaper video"], "wallpaper animated moving live video", "2026-10-25"),
    f("workshop", "desktop", "Steam Workshop", "Wallpaper Engine videos to get in Steam", "steam", [], ["isla-workshop open"], "wallpaper engine workshop steam video live animated", "2026-10-26"),
    f("wallhaven", "desktop", "Wallhaven", "Search and download wallpapers", "imageSearch", ["SUPER ALT, W"], ["isla-wallhaven open"], "wallpaper wallpapers background browse download", "2026-10-24"),
    f("dark", "desktop", "Dark mode", "Light or dark; GTK and apps follow", "themeLightDark", ["SUPER SHIFT, T"], ["isla-theme toggle", "isla-theme mode", "isla appearance"], "dark light theme mode", "2026-10-24", { tile: "dark" }),
    f("appearance", "desktop", "Appearance", "Colors from the wallpaper, or built in", "palette", [], ["isla-theme open", "isla-theme source", "isla-theme image"], "colors palette matugen theme accent", "2026-10-24"),
    f("keyboard", "desktop", "Keyboard layouts", "Their order, and the layout on the island", "translate", [], [], "keyboard layout language input", "2026-10-24"),
    f("control", "system", "Control center", "Quick toggles and the system pages", "tune", ["SUPER, C"], ["isla toggleControl", "isla openControl"], "settings quick toggles super+c", "2026-10-23"),
    f("sound", "system", "Sound", "Outputs, inputs and app volumes", "volumeHigh", [], [], "audio volume speakers microphone output input", "2026-10-23"),
    f("network", "system", "Network", "Wi-Fi and wired", "wifi", [], [], "internet ethernet wired wifi connection", "2026-10-23"),
    f("bluetooth", "system", "Bluetooth", "Devices and pairing", "bluetooth", [], [], "devices pair headphones mouse keyboard", "2026-10-24"),
    f("display", "system", "Display", "Brightness over DDC/CI, night light and monitors", "brightness", [], ["isla-display set"], "brightness screen monitors ddc night light warmth", "2026-10-24"),
    f("displays", "system", "Displays", "Resolution, scale and refresh rate", "monitor", [], [], "resolution scale refresh rate hz monitors arrangement", "2026-10-24"),
    f("media-keys", "system", "Volume and media keys", "Volume, microphone, media and brightness, each with its OSD", "volumeMedium", [", XF86AudioRaiseVolume", ", XF86AudioLowerVolume", ", XF86AudioMute", ", XF86AudioMicMute", ", XF86AudioPlay", ", XF86AudioPause", ", XF86AudioNext", ", XF86AudioPrev", ", XF86MonBrightnessUp", ", XF86MonBrightnessDown"], ["isla volume", "isla mic", "isla spotify", "isla-display up", "isla-display down"], "volume media keys brightness osd mute", "2026-10-05", { hint: "Their own keys" }),
    f("night", "system", "Night light", "Warmer colors, by hand or from sunset", "sunThermometer", [], ["isla-night toggle", "isla-night on", "isla-night off", "isla-night warmth"], "night light warm warmth blue filter sunset", "2026-10-24", { tile: "night" }),
    f("monitors-off", "system", "Turn off monitors", "Any key or the mouse wakes them", "monitorOff", ["SUPER SHIFT, O"], ["isla-display monitorsOff"], "monitors screen off dpms blank", "2026-10-24"),
    f("power-mode", "system", "Power mode", "Power saver, Balanced or Performance", "balanced", [], ["isla-power cycle", "isla-power set"], "power mode performance balanced saver", "2026-10-24"),
    f("awake", "system", "Keep awake", "No lock and no monitors off for a while", "coffee", [], [], "keep awake caffeine idle inhibit", "2026-10-24", { tile: "awake" }),
    f("game", "system", "Game mode", "Do not disturb, the minimal pill and Performance", "gamepad", [], [], "game mode gaming performance", "2026-10-24", { tile: "game" }),
    f("inuse", "system", "In use", "Apps using the microphone, a camera or the screen", "microphone", [], [], "privacy microphone camera screen share in use", "2026-10-24"),
    f("system", "system", "System", "CPU, GPU, memory, disks and network", "chip", ["SUPER, M"], ["isla-system toggle", "isla-system open", "isla-system close"], "cpu gpu memory ram disk processes btop monitor", "2026-10-24"),
    f("vpn", "system", "VPN", "NordVPN and its countries", "vpnOn", [], [], "vpn nordvpn country", "2026-10-10", { tile: "vpn" }),
    f("tailscale", "system", "Tailscale", "Your tailnet, its peers and the exit node", "vpn", [], [], "tailscale tailnet exit node peers", "2026-10-24"),
    f("focus", "system", "Focus", "Blocks distracting sites and apps in work hours", "focus", [], [], "focus block distraction sites apps social x twitter reddit work hours unlock pause", "2026-12-09"),
    f("focus-settings", "system", "Focus sites and apps", "What Focus blocks, and on which days and hours", "focus", [], [], "focus block list sites apps schedule work hours", "2026-12-09"),
    f("nixos", "system", "NixOS switch", "Builds this computer's configuration and switches", "nix", [], [], "nixos switch rebuild update generation", "2026-10-24"),
    f("location", "system", "Location", "For the weather and the sunset of night light", "mapMarker", [], [], "location city place weather sunset", "2026-10-24"),
    f("privacy", "system", "Clipboard and privacy", "Clipboard history and the in-use dots", "clipboard", [], [], "privacy clipboard history dots", "2026-10-24"),
    f("polkit", "system", "Administrator prompts", "Apps ask for your password over a dimmed desktop", "shieldLock", [], ["isla-polkit status", "isla-polkit cancel"], "polkit password administrator sudo", "2026-10-24", { opens: false, hint: "Shows by itself" }),
    f("lock", "session", "Lock", "Locks the screen at once", "lock", ["SUPER, L"], [], "lock screen", "2026-10-24"),
    f("lockidle", "session", "Lock and idle", "When the screen locks and the monitors turn off", "lockClock", [], [], "lock idle timeout sleep hypridle", "2026-10-24"),
    f("suspend", "session", "Suspend", "Locks first, then the computer sleeps", "powerSleep", [], [], "suspend sleep", "2026-10-24"),
    f("logout", "session", "Log out", "Asks first, 10 s countdown", "logout", [], [], "log out logout exit hyprland", "2026-10-24"),
    f("reboot", "session", "Restart", "Asks first, 10 s countdown", "restart", [], [], "reboot restart", "2026-10-24"),
    f("poweroff", "session", "Shut down", "Asks first, 10 s countdown", "power", [], [], "power off shutdown poweroff", "2026-10-24"),
    f("emergency", "session", "Emergency restart", "Restarts a frozen island; locks stay locked", "reload", ["CTRL ALT, BackSpace"], [], "frozen restart island emergency", "2026-10-24", { opens: false }),
    f("features", "island", "Features", "Everything Isla does, and how to open it", "compassOutline", ["SUPER, code:61", "SUPER, code:97"], ["isla-guide toggle", "isla-guide open", "isla-guide close"], "features help shortcuts keys ? what guide cheat sheet", "2026-10-27"),
    f("panel", "island", "Panel", "Every glance and app; Super twice opens it too", "dashboard", ["SUPER, I"], ["isla toggleHome"], "panel hub home glances apps", "2026-10-05"),
    f("notifications", "island", "Notifications", "The history, Pending and replies", "bell", [], ["isla-notifications invokeLatest"], "notifications history pending messages", "2026-10-05"),
    f("clear-notifications", "island", "Clear notifications", "Off every island; the history keeps them", "clearAll", ["SUPER SHIFT, N"], ["isla-notifications clearActive"], "clear notifications dismiss", "2026-10-05"),
    f("dnd", "island", "Do not disturb", "Banners wait in the history", "bellOff", [], ["isla toggleDnd"], "do not disturb dnd quiet silence", "2026-10-05", { tile: "dnd" }),
    f("timer", "island", "Timer", "Timer, stopwatch and alarms", "timerGlance", [], [], "timer stopwatch alarm countdown", "2026-10-06"),
    f("weather", "island", "Weather", "Today and the next days", "cloudy", [], [], "weather forecast temperature", "2026-10-06"),
    f("media", "island", "Media", "What plays now, and what comes next", "music", [], [], "media music now playing queue", "2026-10-06"),
    f("lyrics", "island", "Lyrics", "The song playing, line by line", "formatQuoteOpen", [], [], "lyrics song words karaoke", "2026-10-06"),
    f("agents", "island", "Agents", "Paseo's agents, their prompts and answers", "robot", [], [], "agents paseo claude codex prompts", "2026-10-11"),
    f("notes", "island", "Scratchpad", "One plain text note", "noteText", ["SUPER, N"], ["isla-notes toggle", "isla-notes open", "isla-notes close"], "notes note scratchpad jot write text", "2026-10-24"),
    f("glances", "island", "Glances by key", "Next, previous, open, or jump to one", "carousel", ["SUPER ALT, bracketright", "SUPER ALT, bracketleft", "SUPER ALT, down", "SUPER ALT, up", "SUPER ALT, home", "SUPER ALT, 1", "SUPER ALT, 2", "SUPER ALT, 3", "SUPER ALT, 4", "SUPER ALT, 5", "SUPER ALT, 6", "SUPER ALT, 7", "SUPER ALT, 8", "SUPER ALT, 9"], ["isla glanceNext", "isla glancePrev", "isla glanceOpen", "isla glanceClose", "isla glanceDismiss", "isla glanceHome", "isla glanceJump"], "glances carousel next previous jump", "2026-10-06"),
    f("bubbles", "island", "Bubbles", "A glance popped out beside the pill", "popOut", ["SUPER ALT, B"], ["isla glanceDetach"], "bubble pop out detach", "2026-10-06"),
    f("quick-actions", "island", "Quick actions", "A glance's menu: right click it, or Shift+F10", "dotsCircle", [], ["isla glanceMenu"], "quick actions menu right click", "2026-10-06"),
    f("edit", "island", "Edit glances", "Reorder, and choose what the pill shows", "reorder", [], [], "edit glances reorder pill", "2026-10-06"),
    f("pin", "island", "Pin expanded pill", "The expanded pill as the rest form", "dockTop", [], ["isla togglePinned"], "pin expanded pill rest", "2026-10-06"),
    f("keep-open", "island", "Keep open", "An app stays on screen when you click outside", "keepOpen", [], ["isla toggleKeepOpen"], "keep open app pin", "2026-10-23", { opens: false, hint: "Beside an open app" }),
    f("size", "island", "Interface size", "The whole island bigger or smaller", "magnifyPlus", ["SUPER ALT, equal", "SUPER ALT, minus", "SUPER ALT, 0"], ["isla uiScale"], "size scale zoom bigger smaller", "2026-10-06"),
    f("demo", "island", "Demo mode", "Hides messages and names for recordings", "incognito", ["SUPER ALT, P"], ["isla demo", "isla demoNotify"], "demo recording hide privacy stream", "2026-10-06"),
    f("island", "island", "Island settings", "Appearance, size and glances", "island", [], [], "preferences island appearance theme size glances", "2026-10-06")
];

// The registry, the areas and the map's columns (a library's top-level
// const is not visible from QML).
function all() {
    return FEATURES;
}

function areas() {
    return AREAS;
}

function columns() {
    return COLUMNS;
}

function byId(id) {
    return FEATURES.find(e => e.id === id) ?? null;
}

// The newest `added` day, "YYYY-MM-DD".
function newest() {
    return FEATURES.reduce((top, e) => e.added > top ? e.added : top, "");
}

const MODS = { SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift" };
const NAMES = { grave: "`", comma: ",", "code:61": "/", "code:97": "/", bracketleft: "[", bracketright: "]", equal: "=", minus: "-", BackSpace: "Backspace", Super_L: "", down: "Down", up: "Up", home: "Home" };

// A bind's keys as keycap words: "SUPER SHIFT, D" is ["Super", "Shift",
// "D"]; a tap of Super alone is ["Super"].
function caps(bind) {
    const [mods, key] = bind.split(",").map(s => s.trim());
    const out = mods.split(" ").filter(m => m !== "").map(m => MODS[m] ?? m);
    const name = key in NAMES ? NAMES[key] : key.length === 1 ? key.toUpperCase() : key;
    return name === "" ? out : out.concat([name]);
}

// The first bind's keycaps; a typed prefix ("=") as one cap; [] when it
// has neither, or shows words instead (`hint`).
function keycaps(entry) {
    if (entry.keys.length === 0)
        return entry.hint && entry.hint.length === 1 ? [entry.hint] : [];
    return entry.hint ? [] : caps(entry.keys[0]);
}

// "Super+Shift+D", for a line or a tooltip; "" without a bind.
function keyText(entry) {
    return entry.keys.length > 0 && !entry.hint ? caps(entry.keys[0]).join("+") : "";
}

// Whether `entry` holds every word of `query` in its name, line or words.
function matches(entry, query) {
    const terms = String(query ?? "").toLowerCase().split(/\s+/).filter(t => t !== "");
    const hay = (entry.name + " " + entry.line + " " + entry.words).toLowerCase();
    return terms.every(t => hay.includes(t));
}
