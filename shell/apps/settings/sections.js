// The Settings app's sidebar: its groups and sections in order, each with its title, glyph key and the Control center page it hosts, if any.
.pragma library

// HANDOFF "Slice 15". `control` names the Control center page a section
// hosts (its `go(name)` maps back here); `needs` hides a section until
// the host has what it depends on ("lock": modules.isla.lock).
const groups = [
    { title: QT_TR_NOOP("System"), items: [
        { id: "network", title: QT_TR_NOOP("Network"), glyph: "lan", control: "network", sub: QT_TR_NOOP("Wired and Wi-Fi, VPN") }, // i18n: not text
        { id: "bluetooth", title: QT_TR_NOOP("Bluetooth"), glyph: "bluetooth", control: "bluetooth", sub: QT_TR_NOOP("Pair and connect devices") }, // i18n: not text
        { id: "sound", title: QT_TR_NOOP("Sound"), glyph: "volumeHigh", control: "sound", sub: QT_TR_NOOP("Outputs, inputs and app volumes") }, // i18n: not text
        { id: "camera", title: QT_TR_NOOP("Camera"), glyph: "camera", sub: QT_TR_NOOP("The floating camera, its shape and picture") }, // i18n: not text
        { id: "displays", title: QT_TR_NOOP("Displays"), glyph: "monitor", control: "display", sub: QT_TR_NOOP("Brightness and night light") }, // i18n: not text
        { id: "power", title: QT_TR_NOOP("Power"), glyph: "power", control: "power", sub: QT_TR_NOOP("Power mode, keep awake and the session") }, // i18n: not text
        { id: "games", title: QT_TR_NOOP("Games"), glyph: "gamepad", sub: QT_TR_NOOP("Frame rate, pacing and the overlay") }, // i18n: not text
        { id: "location", title: QT_TR_NOOP("Location"), glyph: "mapMarker", sub: QT_TR_NOOP("For the weather and night light") } // i18n: not text
    ] },
    { title: QT_TR_NOOP("Look"), items: [
        { id: "appearance", title: QT_TR_NOOP("Appearance"), glyph: "themeLightDark", control: "appearance", sub: QT_TR_NOOP("Light and dark, and their themes") }, // i18n: not text
        { id: "wallpaper", title: QT_TR_NOOP("Wallpaper"), glyph: "palette", control: "wallpaper", sub: QT_TR_NOOP("Images, shaders and videos per monitor") } // i18n: not text
    ] },
    { title: QT_TR_NOOP("Session"), items: [
        { id: "lockidle", title: QT_TR_NOOP("Lock and idle"), glyph: "lock", needs: "lock", sub: QT_TR_NOOP("When the screen locks and the monitors sleep") }, // i18n: not text
        { id: "focus", title: QT_TR_NOOP("Focus"), glyph: "focus", sub: QT_TR_NOOP("Quiet hours for work") }, // i18n: not text
        { id: "keyboard", title: QT_TR_NOOP("Keyboard"), glyph: "keyboard", sub: QT_TR_NOOP("Layouts and the order they cycle in") }, // i18n: not text
        { id: "privacy", title: QT_TR_NOOP("Clipboard and privacy"), glyph: "clipboard", sub: QT_TR_NOOP("What is kept, and who is listening") } // i18n: not text
    ] },
    { title: "Isla", items: [ // i18n: not text
        { id: "apps", title: QT_TR_NOOP("Apps"), glyph: "dashboard", sub: QT_TR_NOOP("Which apps the island runs") }, // i18n: not text
        { id: "island", title: QT_TR_NOOP("Island"), glyph: "island", sub: QT_TR_NOOP("How the pill looks and behaves") }, // i18n: not text
        { id: "mail", title: QT_TR_NOOP("Mail"), glyph: "mail", needs: "mail", sub: QT_TR_NOOP("Accounts, notifications and rules") }, // i18n: not text
        { id: "features", title: QT_TR_NOOP("Features"), glyph: "star", sub: QT_TR_NOOP("What Isla can do, and what is new") }, // i18n: not text
        { id: "plugins", title: QT_TR_NOOP("Plugins"), glyph: "puzzle", sub: QT_TR_NOOP("Add to Isla, and take away") }, // i18n: not text
        { id: "about", title: QT_TR_NOOP("About"), glyph: "information", sub: QT_TR_NOOP("Versions of everything underneath") } // i18n: not text
    ] }
];

// A section with its words in the chosen language; its id stays.
function translated(section) {
    return Object.assign({}, section, { title: qsTr(section.title), sub: qsTr(section.sub) });
}

// The groups with the sections `has` (a set of `needs` names) allows.
function visible(has) {
    return groups.map(g => ({ title: qsTr(g.title), items: g.items.filter(s => !s.needs || has.includes(s.needs)).map(translated) })).filter(g => g.items.length > 0);
}

// Every section shown, in sidebar order.
function flat(has) {
    return visible(has).reduce((all, g) => all.concat(g.items), []);
}

// The section hosting Control center page `name` ("display" is Displays).
function forControl(name) {
    for (const g of groups)
        for (const s of g.items)
            if (s.control === name || s.id === name)
                return s.id;
    return "";
}
