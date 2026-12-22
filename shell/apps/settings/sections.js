// The Settings app's sidebar: its groups and sections in order, each with its title, glyph key and the Control center page it hosts, if any.
.pragma library

// HANDOFF "Slice 15". `control` names the Control center page a section
// hosts (its `go(name)` maps back here); `needs` hides a section until
// the host has what it depends on ("lock": modules.isla.lock).
const groups = [
    { title: "System", items: [
        { id: "network", title: "Network", glyph: "lan", control: "network", sub: "Wired and Wi-Fi, VPN" },
        { id: "bluetooth", title: "Bluetooth", glyph: "bluetooth", control: "bluetooth", sub: "Pair and connect devices" },
        { id: "sound", title: "Sound", glyph: "volumeHigh", control: "sound", sub: "Outputs, inputs and app volumes" },
        { id: "displays", title: "Displays", glyph: "monitor", control: "display", sub: "Brightness and night light" },
        { id: "power", title: "Power", glyph: "power", control: "power", sub: "Power mode, keep awake and the session" },
        { id: "games", title: "Games", glyph: "gamepad", sub: "Frame rate, pacing and the overlay" },
        { id: "location", title: "Location", glyph: "mapMarker", sub: "For the weather and night light" }
    ] },
    { title: "Look", items: [
        { id: "appearance", title: "Appearance", glyph: "themeLightDark", control: "appearance", sub: "Light and dark, and their themes" },
        { id: "wallpaper", title: "Wallpaper", glyph: "palette", control: "wallpaper", sub: "Images, shaders and videos per monitor" }
    ] },
    { title: "Session", items: [
        { id: "lockidle", title: "Lock and idle", glyph: "lock", needs: "lock", sub: "When the screen locks and the monitors sleep" },
        { id: "focus", title: "Focus", glyph: "focus", sub: "Quiet hours for work" },
        { id: "keyboard", title: "Keyboard", glyph: "keyboard", sub: "Layouts and the order they cycle in" },
        { id: "privacy", title: "Clipboard and privacy", glyph: "clipboard", sub: "What is kept, and who is listening" }
    ] },
    { title: "Isla", items: [
        { id: "island", title: "Island", glyph: "island", sub: "How the pill looks and behaves" },
        { id: "mail", title: "Mail", glyph: "mail", sub: "Accounts, notifications and rules" },
        { id: "features", title: "Features", glyph: "star", sub: "What Isla can do, and what is new" },
        { id: "plugins", title: "Plugins", glyph: "puzzle", sub: "Add to Isla, and take away" },
        { id: "about", title: "About", glyph: "information", sub: "Versions of everything underneath" }
    ] }
];

// The groups with the sections `has` (a set of `needs` names) allows.
function visible(has) {
    return groups.map(g => ({ title: g.title, items: g.items.filter(s => !s.needs || has.includes(s.needs)) })).filter(g => g.items.length > 0);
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
