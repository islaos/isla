// The screen recorder results' English titles, which a search matches in any language.
.pragma library

const STOP = "Stop recording"; // i18n: not text

// What each audio adds to a recording's name, as RecorderResults' titles do.
const AUDIO = {
    none: " without sound", // i18n: not text
    mic: " with the microphone", // i18n: not text
    system: " with system audio", // i18n: not text
    both: " with system audio and the microphone", // i18n: not text
};

function english(name, audio) {
    return name + AUDIO[audio];
}
