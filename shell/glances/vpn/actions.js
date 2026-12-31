// The VPN glance's quick actions and menu head: power for the state, the recent countries, and the country list.
.pragma library
.import "words.js" as Words

// `v` is the Vpn singleton (qs.services.vpn).
function head(v) {
    return { glyph: Words.shield(v), text: "VPN ", bold: Words.short(v) }; // i18n: not text
}

// Opens the card where the menu is: on the island, or grown from its bubble.
function openCard(deck, e) {
    if (e && e.side) deck.bubbles.openCard(e.key);
    else deck.open(e);
}

function powerRow(v) {
    if (v.busy)
        return {
            label: v.state === "connecting" ? qsTrId("glances.actions.cancel") : qsTrId("glances.actions.turningOff"),
            glyph: Words.glyph("power"),
            run: () => v.disconnect(),
        };
    if (v.on)
        return { label: qsTrId("glances.actions.turnOff"), glyph: Words.glyph("power"), run: () => v.disconnect() }; // i18n: not text
    return {
        label: qsTrId("glances.actions.turnOn"),
        glyph: Words.glyph("power"),
        hint: v.name(v.preferred),
        run: () => v.connect(v.preferred),
    };
}

// Up to three recent countries, not the one on (or the one Turn on picks).
function recentRows(v) {
    const skip = v.on || v.busy ? v.countryId : v.preferred;
    return v.recent
        .filter((id) => id !== skip)
        .slice(0, 3)
        .map((id) => ({
            label: v.name(id),
            glyph: Words.glyph("earth"),
            run: () => v.connect(id),
        }));
}

// Up to three other Pritunl profiles, not the one on (or the one Turn on picks).
function profileRows(v) {
    const skip = v.on || v.busy ? v.countryId : v.preferred;
    return v.profiles
        .filter((p) => p.id !== skip)
        .slice(0, 3)
        .map((p) => ({
            label: p.name,
            glyph: Words.glyph("key"),
            run: () => v.connect(p.id, ""),
        }));
}

function rows(v) {
    if (v.isPritunl) {
        const pick = { label: qsTrId("glances.actions.chooseAProfile"), glyph: Words.glyph("key"), run: openCard }; // i18n: not text
        if (!v.profiles.length) return [pick];
        return [powerRow(v)].concat(profileRows(v), [pick]);
    }
    const pick = { label: qsTrId("glances.actions.chooseACountry"), glyph: Words.glyph("search"), run: openCard }; // i18n: not text
    if (Words.needsLogin(v))
        return [
            {
                label: qsTrId("glances.actions.logIn"),
                glyph: Words.glyph("login"),
                hint: "NordVPN", // i18n: not text
                run: () => v.login(),
            },
            pick,
        ]; // i18n: not text
    return [powerRow(v)].concat(recentRows(v), [pick]);
}
