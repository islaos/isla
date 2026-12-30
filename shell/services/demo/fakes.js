// Demo mode's invented notifications by kind (slack, whatsapp, discord, telegram, calendar, generic): sender, text, picture and what a click opens.
.pragma library

// `entry` is the desktop entry the island's own apps answer to; `reply`
// offers Reply (a fake send); `face` draws an initials picture in `hue`;
// `opens` is the app a click opens ("" for none).
const notices = {
    slack: [
        {
            app: "Slack", // i18n: not text
            entry: "isla-slack",
            summary: "Ana Souza", // i18n: not text
            body: () => qsTr("The new onboarding screens are up in #design, can you take a look before the review?"),
            face: "AS", // i18n: not text
            hue: "#5b8def",
            reply: true,
            opens: "slack",
        },
        {
            app: "Slack", // i18n: not text
            entry: "isla-slack",
            summary: "#design", // i18n: not text
            body: () => qsTr("Lucas Prado: Shipped the icon refresh, thanks everyone!"),
            face: "LP", // i18n: not text
            hue: "#e5793b",
            reply: true,
            opens: "slack",
        },
        {
            app: "Slack", // i18n: not text
            entry: "isla-slack",
            summary: "Marina Costa", // i18n: not text
            body: () => qsTr("Lunch at 12:30? I'm buying."),
            face: "MC", // i18n: not text
            hue: "#3fae7a",
            reply: true,
            opens: "slack",
        },
    ],
    whatsapp: [
        {
            app: "WhatsApp", // i18n: not text
            entry: "isla-whatsapp",
            summary: "Lucas Prado", // i18n: not text
            body: () => qsTr("Are we still on for dinner on Friday? I booked a table for 8."),
            face: "LP", // i18n: not text
            hue: "#e5793b",
            reply: true,
            opens: "whatsapp",
        },
        {
            app: "WhatsApp", // i18n: not text
            entry: "isla-whatsapp",
            summary: () => qsTr("Beach trip"),
            body: () => qsTr("Rafael Lima: Who's bringing the speaker?"),
            face: "BT", // i18n: not text
            hue: "#c05ccf",
            reply: true,
            opens: "whatsapp",
        },
        {
            app: "WhatsApp", // i18n: not text
            entry: "isla-whatsapp",
            summary: "Ana Souza", // i18n: not text
            body: () => qsTr("Landing in 20 min, see you at arrivals!"),
            face: "AS", // i18n: not text
            hue: "#5b8def",
            reply: true,
            opens: "whatsapp",
        },
    ],
    discord: [
        {
            app: "Discord", // i18n: not text
            entry: "isla-discord",
            summary: "Rafael Lima (#raid-night, Night Owls)", // i18n: not text
            body: () => qsTr("Starting in 10, grab your gear!"),
            face: "RL", // i18n: not text
            hue: "#5865f2",
            reply: false,
            opens: "discord",
        },
        {
            app: "Discord", // i18n: not text
            entry: "isla-discord",
            summary: "Marina Costa", // i18n: not text
            body: () => qsTr("Did you see the patch notes? The new map looks huge."),
            face: "MC", // i18n: not text
            hue: "#3fae7a",
            reply: false,
            opens: "discord",
        },
    ],
    telegram: [
        {
            app: "Telegram", // i18n: not text
            entry: "isla-telegram",
            summary: "Lucas Prado", // i18n: not text
            body: () => qsTr("Sent you the photos from the trip, check the shared album."),
            face: "LP", // i18n: not text
            hue: "#2aabee",
            reply: false,
            opens: "telegram",
        },
        {
            app: "Telegram", // i18n: not text
            entry: "isla-telegram",
            summary: () => qsTr("Book club"),
            body: () => qsTr("Ana Souza: Next pick is up, vote by Sunday!"),
            face: "BC", // i18n: not text
            hue: "#c05ccf",
            reply: false,
            opens: "telegram",
        },
    ],
    calendar: [
        {
            app: "Calendar", // i18n: not text
            entry: "isla-calendar",
            summary: () => qsTr("Daily standup"),
            body: () => qsTr("In 10 min, Room 2"),
            face: "",
            hue: "",
            reply: false,
            opens: "calendar",
        },
        {
            app: "Calendar", // i18n: not text
            entry: "isla-calendar",
            summary: () => qsTr("Design review"),
            body: () => qsTr("In 5 min, with Ana Souza and 3 others"),
            face: "",
            hue: "",
            reply: false,
            opens: "calendar",
        },
    ],
    generic: [
        {
            app: "Updates", // i18n: not text
            entry: "",
            summary: () => qsTr("Updates installed"),
            body: () => qsTr("Everything is up to date. Restart when you are ready."),
            face: "",
            hue: "",
            reply: false,
            opens: "",
        },
        {
            app: "Backup", // i18n: not text
            entry: "",
            summary: () => qsTr("Backup finished"),
            body: () => qsTr("248 photos copied to the cloud."),
            face: "",
            hue: "",
            reply: false,
            opens: "",
        },
    ],
};

// An initials disc as SVG, the fake sender's picture.
function faceSvg(initials, hue, font) {
    return `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><circle cx="64" cy="64" r="64" fill="${hue}"/><text x="64" y="80" text-anchor="middle" font-family="${font}" font-size="46" font-weight="700" fill="#ffffff">${initials}</text></svg>`; // i18n: not text
}
