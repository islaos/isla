// The Focus glance's quick actions and menu head: Unlock (or Cancel, Block now) for the state, and Edit Focus in the Settings app.
.pragma library
.import "words.js" as Words
.import "../../services/i18n/emphasis.js" as Emphasis

// `f` is Focus, `u` FocusUnlock, `g` Theme.glyph, `settings` opens the
// Settings app's Focus on a deck.
function head(f, u, g) {
    return Object.assign({ glyph: g.focus }, Emphasis.split(qsTrId("glances.actions.focus"), [Words.short(f, u)]));
}

// Opens the card where the menu is: on the island, or grown from its bubble.
function openCard(deck, e) {
    if (e && e.side) deck.bubbles.openCard(e.key);
    else deck.open(e);
}

function stateRow(f, u, g) {
    switch (Words.state(f, u)) {
        case "unlocking":
            return { label: qsTrId("glances.actions.keepFocusing"), glyph: g.close, run: () => u.cancel() };
        case "on":
            return {
                label: qsTrId("glances.actions.unlock"),
                glyph: g.timerSand,
                hint: qsTrId("glances.actions.after60S"),
                run: (deck, e) => {
                    u.start();
                    openCard(deck, e);
                },
            };
        case "paused":
            return { label: qsTrId("glances.actions.blockNow"), glyph: g.focus, run: () => f.resume() };
    }
    return null;
}

function rows(f, u, g, settings) {
    const out = [];
    const row = stateRow(f, u, g);
    if (row) out.push(row);
    out.push({ label: qsTrId("glances.actions.editFocus"), glyph: g.settings, run: (deck) => settings(deck) });
    return out;
}
