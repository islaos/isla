// Demo mode's invented notifications by kind (slack, whatsapp, discord, telegram, calendar, generic): sender, text, picture and what a click opens.
.pragma library

// `entry` is the desktop entry the island's own apps answer to; `reply`
// offers Reply (a fake send); `face` draws an initials picture in `hue`;
// `opens` is the app a click opens ("" for none).
const notices = {
    slack: [
        {
            app: "Slack",
            entry: "isla-slack",
            summary: "Ana Souza",
            body: "The new onboarding screens are up in #design, can you take a look before the review?",
            face: "AS",
            hue: "#5b8def",
            reply: true,
            opens: "slack",
        },
        {
            app: "Slack",
            entry: "isla-slack",
            summary: "#design",
            body: "Lucas Prado: Shipped the icon refresh, thanks everyone!",
            face: "LP",
            hue: "#e5793b",
            reply: true,
            opens: "slack",
        },
        {
            app: "Slack",
            entry: "isla-slack",
            summary: "Marina Costa",
            body: "Lunch at 12:30? I'm buying.",
            face: "MC",
            hue: "#3fae7a",
            reply: true,
            opens: "slack",
        },
    ],
    whatsapp: [
        {
            app: "WhatsApp",
            entry: "isla-whatsapp",
            summary: "Lucas Prado",
            body: "Are we still on for dinner on Friday? I booked a table for 8.",
            face: "LP",
            hue: "#e5793b",
            reply: true,
            opens: "whatsapp",
        },
        {
            app: "WhatsApp",
            entry: "isla-whatsapp",
            summary: "Beach trip",
            body: "Rafael Lima: Who's bringing the speaker?",
            face: "BT",
            hue: "#c05ccf",
            reply: true,
            opens: "whatsapp",
        },
        {
            app: "WhatsApp",
            entry: "isla-whatsapp",
            summary: "Ana Souza",
            body: "Landing in 20 min, see you at arrivals!",
            face: "AS",
            hue: "#5b8def",
            reply: true,
            opens: "whatsapp",
        },
    ],
    discord: [
        {
            app: "Discord",
            entry: "isla-discord",
            summary: "Rafael Lima (#raid-night, Night Owls)",
            body: "Starting in 10, grab your gear!",
            face: "RL",
            hue: "#5865f2",
            reply: false,
            opens: "discord",
        },
        {
            app: "Discord",
            entry: "isla-discord",
            summary: "Marina Costa",
            body: "Did you see the patch notes? The new map looks huge.",
            face: "MC",
            hue: "#3fae7a",
            reply: false,
            opens: "discord",
        },
    ],
    telegram: [
        {
            app: "Telegram",
            entry: "isla-telegram",
            summary: "Lucas Prado",
            body: "Sent you the photos from the trip, check the shared album.",
            face: "LP",
            hue: "#2aabee",
            reply: false,
            opens: "telegram",
        },
        {
            app: "Telegram",
            entry: "isla-telegram",
            summary: "Book club",
            body: "Ana Souza: Next pick is up, vote by Sunday!",
            face: "BC",
            hue: "#c05ccf",
            reply: false,
            opens: "telegram",
        },
    ],
    calendar: [
        {
            app: "Calendar",
            entry: "isla-calendar",
            summary: "Daily standup",
            body: "In 10 min, Room 2",
            face: "",
            hue: "",
            reply: false,
            opens: "calendar",
        },
        {
            app: "Calendar",
            entry: "isla-calendar",
            summary: "Design review",
            body: "In 5 min, with Ana Souza and 3 others",
            face: "",
            hue: "",
            reply: false,
            opens: "calendar",
        },
    ],
    generic: [
        {
            app: "Updates",
            entry: "",
            summary: "Updates installed",
            body: "Everything is up to date. Restart when you are ready.",
            face: "",
            hue: "",
            reply: false,
            opens: "",
        },
        {
            app: "Backup",
            entry: "",
            summary: "Backup finished",
            body: "248 photos copied to the cloud.",
            face: "",
            hue: "",
            reply: false,
            opens: "",
        },
    ],
};

// An initials disc as SVG, the fake sender's picture.
function faceSvg(initials, hue, font) {
    return `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><circle cx="64" cy="64" r="64" fill="${hue}"/><text x="64" y="80" text-anchor="middle" font-family="${font}" font-size="46" font-weight="700" fill="#ffffff">${initials}</text></svg>`;
}
