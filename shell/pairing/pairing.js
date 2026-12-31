// The pairing card's words by request kind: its title, the line under it, whether it shows a code or takes one, its buttons and its foot.
.pragma library
.import "../services/i18n/fill.js" as Sentence

// packages/isla-system/PROTOCOL.md's kinds. `entry` is the field's length
// (6 for a passkey, up to 16 digits for a PIN, 0 for none); `display`
// kinds show a code to type on the device and only offer Cancel.
function copy(kind, name, service) {
    const fill = (sentence) => Sentence.fill(sentence, [name, service]);
    const pair = fill(qsTrId("pairing.pairing.pairWith"));
    const titled = fill(qsTrId("pairing.pairing.pairWith2"));
    switch (kind) {
        case "confirm":
            return card(pair, qsTrId("pairing.pairing.checkThatItShowsThe"), true, 0);
        case "authorize":
            return card(pair, qsTrId("pairing.pairing.itAsksToPairWithout"), false, 0);
        case "service":
            return card(
                fill(qsTrId("pairing.pairing.allowToConnect")),
                fill(qsTrId("pairing.pairing.itAsksToUse")),
                false,
                0
            );
        case "pinCode":
            return card(pair, fill(qsTrId("pairing.pairing.typeThePinShows")), false, 16);
        case "passkey":
            return card(pair, fill(qsTrId("pairing.pairing.typeThe6DigitCode")), false, 6);
        case "displayPasskey":
            return shown(titled, fill(qsTrId("pairing.pairing.typeThisCodeOnThen")));
        case "displayPinCode":
            return shown(titled, fill(qsTrId("pairing.pairing.typeThisPinOnThen")));
    }
    return card(pair, qsTrId("pairing.pairing.itAsksToPair"), false, 0);
}

function card(title, text, code, entry) {
    return {
        title: title,
        text: text,
        code: code,
        entry: entry,
        display: false,
        accept: code ? qsTrId("pairing.pairing.pair") : qsTrId("pairing.pairing.accept"),
        timeout: qsTrId("pairing.pairing.declinesByItselfInS"),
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
        timeout: qsTrId("pairing.pairing.cancelsByItselfInS"),
    };
}

// Whether `text` answers an entry of `length`: exactly 6 digits for a
// passkey, 1 to 16 for a PIN.
function complete(text, length) {
    return length === 6 ? /^\d{6}$/.test(text) : /^\d{1,16}$/.test(text);
}
