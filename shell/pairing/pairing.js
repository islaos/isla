// The pairing card's words by request kind: its title, the line under it, whether it shows a code or takes one, its buttons and its foot.
.pragma library

// packages/isla-system/PROTOCOL.md's kinds. `entry` is the field's length
// (6 for a passkey, up to 16 digits for a PIN, 0 for none); `display`
// kinds show a code to type on the device and only offer Cancel.
function copy(kind, name, service) {
    const pair = "Pair with " + name + "?";
    const tail = " If you did not start this, decline.";
    switch (kind) {
    case "confirm":
        return card(pair, "Check that it shows the same code." + tail, true, 0);
    case "authorize":
        return card(pair, "It asks to pair without a code." + tail, false, 0);
    case "service":
        return card("Allow " + name + " to connect?", "It asks to use " + service + ". If you did not expect this, decline.", false, 0);
    case "pinCode":
        return card(pair, "Type the PIN " + name + " shows." + tail, false, 16);
    case "passkey":
        return card(pair, "Type the 6 digit code " + name + " shows." + tail, false, 6);
    case "displayPasskey":
        return shown("Pair with " + name, "Type this code on " + name + ", then press Enter on it.");
    case "displayPinCode":
        return shown("Pair with " + name, "Type this PIN on " + name + ", then press Enter on it.");
    }
    return card(pair, "If you did not start this, decline.", false, 0);
}

function card(title, text, code, entry) {
    return {
        title: title,
        text: text,
        code: code,
        entry: entry,
        display: false,
        foot: "Declines by itself in 30 s."
    };
}

function shown(title, text) {
    return {
        title: title,
        text: text,
        code: true,
        entry: 0,
        display: true,
        foot: "Cancels by itself in 30 s."
    };
}

// Whether `text` answers an entry of `length`: exactly 6 digits for a
// passkey, 1 to 16 for a PIN.
function complete(text, length) {
    return length === 6 ? /^\d{6}$/.test(text) : /^\d{1,16}$/.test(text);
}
