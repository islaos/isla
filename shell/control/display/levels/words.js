// The words for a monitor control's choices and game modes.
.pragma library

function choice(id, value) {
    if (value === "off") return qsTrId("display.words.off");
    const words = {
        colorPreset: () => ({
            srgb: "sRGB", // i18n: not text
            k6500: "6500 K", // i18n: not text
            k7500: "7500 K", // i18n: not text
            k9300: "9300 K", // i18n: not text
            user: qsTrId("display.words.user"),
        }),
        overdrive: () => ({
            weak: qsTrId("display.words.weak"),
            medium: qsTrId("display.words.medium"),
            strong: qsTrId("display.words.strong"),
        }),
        lowBlue: () => ({
            level1: qsTrId("display.words.weak"),
            level2: qsTrId("display.words.medium"),
            level3: qsTrId("display.words.strong"),
        }),
        gameMode: () => ({
            fps: "FPS", // i18n: not text
            rts: "RTS", // i18n: not text
            racing: qsTrId("display.words.racing"),
            gamer1: qsTrId("display.words.gamer").arg(1),
            gamer2: qsTrId("display.words.gamer").arg(2),
            gamer3: qsTrId("display.words.gamer").arg(3),
        }),
        frameCounter: () => ({
            topRight: qsTrId("display.words.topRight"),
            bottomRight: qsTrId("display.words.bottomRight"),
            bottomLeft: qsTrId("display.words.bottomLeft"),
            topLeft: qsTrId("display.words.topLeft"),
        }),
    };
    const table = words[id] ? words[id]() : {};
    return table[value] === undefined ? value : table[value];
}

function options(control) {
    return control ? control.choices.map((value) => [value, choice(control.id, value)]) : [];
}

// What picking a game mode did, as the measured monitors behave.
function gameMode(value) {
    if (value === "off") return qsTrId("display.words.theMonitorsOwnPicture");
    if (value === "fps" || value === "rts" || value === "racing") return qsTrId("display.words.bringsItsOwnPicture");
    return value ? qsTrId("display.words.keepsWhatYouSet") : "";
}
