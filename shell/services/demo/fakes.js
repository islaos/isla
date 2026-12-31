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
            body: () => qsTrId("demo.fakes.theNewOnboardingScreensAre"),
            face: "AS", // i18n: not text
            hue: "#5b8def",
            reply: true,
            opens: "slack",
        },
        {
            app: "Slack", // i18n: not text
            entry: "isla-slack",
            summary: "#design", // i18n: not text
            body: () => qsTrId("demo.fakes.lucasPradoShippedTheIcon"),
            face: "LP", // i18n: not text
            hue: "#e5793b",
            reply: true,
            opens: "slack",
        },
        {
            app: "Slack", // i18n: not text
            entry: "isla-slack",
            summary: "Marina Costa", // i18n: not text
            body: () => qsTrId("demo.fakes.lunchAt1230Im"),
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
            body: () => qsTrId("demo.fakes.areWeStillOnFor"),
            face: "LP", // i18n: not text
            hue: "#e5793b",
            reply: true,
            opens: "whatsapp",
        },
        {
            app: "WhatsApp", // i18n: not text
            entry: "isla-whatsapp",
            summary: () => qsTrId("demo.fakes.beachTrip"),
            body: () => qsTrId("demo.fakes.rafaelLimaWhosBringingThe"),
            face: "BT", // i18n: not text
            hue: "#c05ccf",
            reply: true,
            opens: "whatsapp",
        },
        {
            app: "WhatsApp", // i18n: not text
            entry: "isla-whatsapp",
            summary: "Ana Souza", // i18n: not text
            body: () => qsTrId("demo.fakes.landingIn20MinSee"),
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
            body: () => qsTrId("demo.fakes.startingIn10GrabYour"),
            face: "RL", // i18n: not text
            hue: "#5865f2",
            reply: false,
            opens: "discord",
        },
        {
            app: "Discord", // i18n: not text
            entry: "isla-discord",
            summary: "Marina Costa", // i18n: not text
            body: () => qsTrId("demo.fakes.didYouSeeThePatch"),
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
            body: () => qsTrId("demo.fakes.sentYouThePhotosFrom"),
            face: "LP", // i18n: not text
            hue: "#2aabee",
            reply: false,
            opens: "telegram",
        },
        {
            app: "Telegram", // i18n: not text
            entry: "isla-telegram",
            summary: () => qsTrId("demo.fakes.bookClub"),
            body: () => qsTrId("demo.fakes.anaSouzaNextPickIs"),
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
            summary: () => qsTrId("demo.fakes.dailyStandup"),
            body: () => qsTrId("demo.fakes.in10MinRoom2"),
            face: "",
            hue: "",
            reply: false,
            opens: "calendar",
        },
        {
            app: "Calendar", // i18n: not text
            entry: "isla-calendar",
            summary: () => qsTrId("demo.fakes.designReview"),
            body: () => qsTrId("demo.fakes.in5MinWithAna"),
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
            summary: () => qsTrId("demo.fakes.updatesInstalled"),
            body: () => qsTrId("demo.fakes.everythingIsUpToDate"),
            face: "",
            hue: "",
            reply: false,
            opens: "",
        },
        {
            app: "Backup", // i18n: not text
            entry: "",
            summary: () => qsTrId("demo.fakes.backupFinished"),
            body: () => qsTrId("demo.fakes.248PhotosCopiedToThe"),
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
