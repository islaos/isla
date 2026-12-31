// The Settings app's sidebar: its groups and sections in order, each with its title, glyph key and the Control center page it hosts, if any.
.pragma library
.import "system-sections.js" as System

// HANDOFF "Slice 15". `control` names the Control center page a section
// hosts (its `go(name)` maps back here); `needs` hides a section until
// the host has what it depends on ("lock": modules.isla.lock). `glyph` is
// the id when left out.
const groups = [
    {
        title: QT_TRID_NOOP("settings.sections.system"),
        items: System.items,
    },
    {
        title: QT_TRID_NOOP("settings.sections.look"),
        items: [
            {
                id: "appearance",
                title: QT_TRID_NOOP("settings.sections.appearance"),
                glyph: "themeLightDark",
                control: "appearance",
                sub: QT_TRID_NOOP("settings.sections.lightAndDarkAndTheir"),
            },
            {
                id: "wallpaper",
                title: QT_TRID_NOOP("settings.sections.wallpaper"),
                glyph: "palette",
                control: "wallpaper",
                sub: QT_TRID_NOOP("settings.sections.imagesShadersAndVideosPer"),
            },
        ],
    },
    {
        title: QT_TRID_NOOP("settings.sections.session"),
        items: [
            {
                id: "lockidle",
                title: QT_TRID_NOOP("settings.sections.lockAndIdle"),
                glyph: "lock",
                needs: "lock",
                sub: QT_TRID_NOOP("settings.sections.whenTheScreenLocksAnd"),
            },
            {
                id: "focus",
                title: QT_TRID_NOOP("settings.sections.focus"),
                sub: QT_TRID_NOOP("settings.sections.quietHoursForWork"),
            }, // i18n: not text
            {
                id: "keyboard",
                title: QT_TRID_NOOP("settings.sections.keyboard"),
                sub: QT_TRID_NOOP("settings.sections.layoutsAndTheOrderThey"),
            },
            {
                id: "privacy",
                title: QT_TRID_NOOP("settings.sections.clipboardAndPrivacy"),
                glyph: "clipboard",
                sub: QT_TRID_NOOP("settings.sections.whatIsKeptAndWho"),
            },
        ],
    },
    {
        title: "Isla", // i18n: not text
        items: [
            {
                id: "apps",
                title: QT_TRID_NOOP("settings.sections.apps"),
                glyph: "dashboard",
                sub: QT_TRID_NOOP("settings.sections.whichAppsTheIslandRuns"),
            },
            {
                id: "island",
                title: QT_TRID_NOOP("settings.sections.island"),
                sub: QT_TRID_NOOP("settings.sections.howThePillLooksAnd"),
            },
            {
                id: "mail",
                title: QT_TRID_NOOP("settings.sections.mail"),
                needs: "mail",
                sub: QT_TRID_NOOP("settings.sections.accountsNotificationsAndRules"),
            },
            {
                id: "features",
                title: QT_TRID_NOOP("settings.sections.features"),
                glyph: "star",
                sub: QT_TRID_NOOP("settings.sections.whatIslaCanDoAnd"),
            },
            {
                id: "plugins",
                title: QT_TRID_NOOP("settings.sections.plugins"),
                glyph: "puzzle",
                sub: QT_TRID_NOOP("settings.sections.addToIslaAndTake"),
            },
            {
                id: "about",
                title: QT_TRID_NOOP("settings.sections.about"),
                glyph: "information",
                sub: QT_TRID_NOOP("settings.sections.versionsOfEverythingUnderneath"),
            },
        ],
    },
];

// A section with its words in the chosen language; its id stays.
function translated(section) {
    return Object.assign({ glyph: section.id }, section, { title: qsTrId(section.title), sub: qsTrId(section.sub) });
}

// The groups with the sections `has` (a set of `needs` names) allows.
function visible(has) {
    return groups
        .map((g) => ({
            title: qsTrId(g.title),
            items: g.items.filter((s) => !s.needs || has.includes(s.needs)).map(translated),
        }))
        .filter((g) => g.items.length > 0);
}

// Every section shown, in sidebar order.
function flat(has) {
    return visible(has).reduce((all, g) => all.concat(g.items), []);
}

// The section hosting Control center page `name` ("display" is Displays).
function forControl(name) {
    for (const g of groups) for (const s of g.items) if (s.control === name || s.id === name) return s.id;
    return "";
}
