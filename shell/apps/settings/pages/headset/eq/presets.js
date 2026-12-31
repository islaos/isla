// The equalizer's preset curves in dB, for the G325's ten bands (20 Hz to 20 kHz), and which one a set of values is.
.pragma library

const CURVES = {
    bass: [6, 5, 4, 2, 0, 0, 0, 0, 0, 0],
    voice: [-3, -2, -1, 0, 2, 4, 4, 2, 0, -1],
    treble: [0, 0, 0, 0, 0, 1, 2, 4, 5, 6],
};

// Flat fits any headset; the shaped curves only one with these ten bands.
function names(count) {
    return count === 10 ? ["flat", "bass", "voice", "treble", "custom"] : ["flat", "custom"]; // i18n: not text
}

function word(name) {
    const words = {
        flat: qsTrId("settings.headsetPage.flat"),
        bass: qsTrId("settings.headsetPage.bass"),
        voice: qsTrId("settings.headsetPage.voice"),
        treble: qsTrId("settings.headsetPage.treble"),
        custom: qsTrId("settings.headsetPage.custom"),
    };
    return words[name];
}

function curve(name, count) {
    return name === "flat" ? new Array(count).fill(0) : CURVES[name];
}

function match(values) {
    return (
        names(values.length).find(
            (name) => name !== "custom" && curve(name, values.length).every((v, i) => v === values[i])
        ) ?? "custom"
    );
}
