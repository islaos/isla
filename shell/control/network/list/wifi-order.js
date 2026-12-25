// The Wi-Fi lists' order: strongest first, or frozen to the order a row opened in.
.pragma library

function byStrength(list) {
    return list.sort((a, b) => b.signalStrength - a.signalStrength || a.name.localeCompare(b.name));
}

// While a row is open (`frozen` holds the names in their order as it opened,
// new networks after it) nothing moves under the pointer or the form.
function sorted(list, frozen) {
    const at = (n) => {
        const i = frozen.indexOf(n.name);
        return i < 0 ? frozen.length : i;
    };
    return list.sort((a, b) => at(a) - at(b) || b.signalStrength - a.signalStrength || a.name.localeCompare(b.name));
}
