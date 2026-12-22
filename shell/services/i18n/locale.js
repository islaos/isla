// The locale of day and month names, dates and times in `.pragma library` files, which cannot read I18n.locale.
.pragma library

// The interface's language, or the system's locale in English.
function chosen() {
    const code = qsTr("en", "locale code for day and month names");
    return code === "en" ? Qt.locale() : Qt.locale(code);
}

// A number already written with a dot, in the interface's decimal separator. English keeps the dot whatever the system's locale.
function decimal(text) {
    return qsTr("en", "locale code for day and month names") === "en" ? text : text.replace(".", chosen().decimalPoint);
}
