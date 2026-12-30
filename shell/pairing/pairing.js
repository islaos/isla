// The pairing card's words by request kind: its title, the line under it, whether it shows a code or takes one, its buttons and its foot.
.pragma library
.import "../services/i18n/fill.js" as Sentence

// packages/isla-system/PROTOCOL.md's kinds. `entry` is the field's length
// (6 for a passkey, up to 16 digits for a PIN, 0 for none); `display`
// kinds show a code to type on the device and only offer Cancel.
function copy(kind, name, service) {
    const fill = (sentence) => Sentence.fill(sentence, [name, service]);
    const pair = fill(qsTr("Pair with %1?"));
    const titled = fill(qsTr("Pair with %1"));
    switch (kind) {
        case "confirm":
            return card(pair, qsTr("Check that it shows the same code. If you did not start this, decline."), true, 0);
        case "authorize":
            return card(pair, qsTr("It asks to pair without a code."), false, 0);
        case "service":
            return card(fill(qsTr("Allow %1 to connect?")), fill(qsTr("It asks to use %2.")), false, 0);
        case "pinCode":
            return card(pair, fill(qsTr("Type the PIN %1 shows.")), false, 16);
        case "passkey":
            return card(pair, fill(qsTr("Type the 6 digit code %1 shows.")), false, 6);
        case "displayPasskey":
            return shown(titled, fill(qsTr("Type this code on %1, then press Enter on it.")));
        case "displayPinCode":
            return shown(titled, fill(qsTr("Type this PIN on %1, then press Enter on it.")));
    }
    return card(pair, qsTr("It asks to pair."), false, 0);
}

function card(title, text, code, entry) {
    return {
        title: title,
        text: text,
        code: code,
        entry: entry,
        display: false,
        accept: code ? qsTr("Pair") : qsTr("Accept"),
        timeout: qsTr("Declines by itself in %1 s."),
    };
}

function shown(title, text) {
    return {
        title: title,
        text: text,
        code: true,
        entry: 0,
        display: true,
        accept: "",
        timeout: qsTr("Cancels by itself in %1 s."),
    };
}

// Whether `text` answers an entry of `length`: exactly 6 digits for a
// passkey, 1 to 16 for a PIN.
function complete(text, length) {
    return length === 6 ? /^\d{6}$/.test(text) : /^\d{1,16}$/.test(text);
}
