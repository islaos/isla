// The Settings app's sidebar: its groups and sections in order, each with its title, glyph key and the Control center page it hosts, if any.
.pragma library

// HANDOFF "Slice 15". `control` names the Control center page a section
// hosts (its `go(name)` maps back here); `needs` hides a section until
// the host has what it depends on ("lock": modules.isla.lock).
const groups = [
    { title: "System", items: [
        { id: "network", title: "Network", glyph: "wifi", control: "network" },
        { id: "bluetooth", title: "Bluetooth", glyph: "bluetooth", control: "bluetooth" },
        { id: "sound", title: "Sound", glyph: "volumeHigh", control: "sound" },
        { id: "displays", title: "Displays", glyph: "monitor", control: "display" },
        { id: "power", title: "Power", glyph: "power", control: "power" },
        { id: "games", title: "Games", glyph: "gamepad" },
        { id: "location", title: "Location", glyph: "mapMarker" }
    ] },
    { title: "Look", items: [
        { id: "appearance", title: "Appearance", glyph: "palette", control: "appearance" },
        { id: "wallpaper", title: "Wallpaper", glyph: "image", control: "wallpaper" }
    ] },
    { title: "Session", items: [
        { id: "lockidle", title: "Lock and idle", glyph: "lock", needs: "lock" },
        { id: "focus", title: "Focus", glyph: "focus" },
        { id: "keyboard", title: "Keyboard", glyph: "translate" },
        { id: "privacy", title: "Clipboard and privacy", glyph: "clipboard" }
    ] },
    { title: "Isla", items: [
        { id: "island", title: "Island settings", glyph: "island" },
        { id: "mail", title: "Mail", glyph: "mail" },
        { id: "features", title: "Features", glyph: "compassOutline" },
        { id: "about", title: "About", glyph: "information" }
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
