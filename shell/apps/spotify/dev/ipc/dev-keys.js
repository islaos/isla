// Synthetic keys for the dev IPC: a name such as "ctrl+y" or "Down" becomes the key event the view's handler gets.
.pragma library

const MODS = { shift: Qt.ShiftModifier, ctrl: Qt.ControlModifier, alt: Qt.AltModifier, meta: Qt.MetaModifier };

// Prefix with "shift+", "ctrl+" or "alt+"; a single character types it.
function event(name) {
    const parts = name.length > 1 ? name.split("+") : [name];
    const rest = parts.pop() || "+";
    let modifiers = 0;
    parts.forEach(m => modifiers |= MODS[m.toLowerCase()] || 0);
    const single = rest.length === 1;
    const code = single ? rest.toUpperCase().charCodeAt(0) : Qt["Key_" + rest];
    const text = single ? rest : rest === "Space" ? " " : "";
    return { key: code, modifiers: modifiers, text: text, accepted: false, isAutoRepeat: false, single: single };
}

// Feeds the view's key handler the key, as if typed; "handled" or "passed".
function press(v, name) {
    const ev = event(name);
    const inField = v.browserView.inField;
    const handled = v.handleKey(ev, inField);
    // What a focused TextInput would do with keys the view passes on.
    if (!handled && inField && ev.single && ev.modifiers === 0)
        v.browserView.focusField(v.browserView.query + name);
    return handled ? "handled" : "passed";
}
