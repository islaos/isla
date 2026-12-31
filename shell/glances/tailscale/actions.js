// The Tailscale glance's quick actions and menu head: on or off, the exit node choices, and the card.
.pragma library
.import "words.js" as Words

// `t` is the Tailscale singleton, `g` Theme.glyph.
function head(t, g) {
    return { glyph: g.vpn, text: "Tailscale ", bold: Words.short(t) }; // i18n: not text
}

// Opens the card where the menu is: on the island, or grown from its bubble.
function openCard(deck, e) {
    if (e && e.side) deck.bubbles.openCard(e.key);
    else deck.open(e);
}

function powerRow(t, g) {
    if (t.on) return { label: qsTrId("glances.actions.turnOff"), glyph: g.power, run: () => t.setRunning(false) };
    return { label: qsTrId("glances.actions.turnOn"), glyph: g.power, run: () => t.setRunning(true) };
}

// Exit node off, then up to three online exit nodes, not the one in use.
function exitRows(t, g) {
    if (!t.on || t.exitNodes.length === 0) return [];
    const rows = t.exitNode
        ? [{ label: qsTrId("glances.actions.turnOffExitNode"), glyph: g.close, run: () => t.setExitNode("") }]
        : [];
    const using = t.exitNode ? t.exitNode.id : "";
    return rows.concat(
        t.exitNodes
            .filter((p) => p.online && p.id !== using)
            .slice(0, 3)
            .map((p) => ({
                label: qsTrId("glances.actions.use").arg(p.name),
                glyph: g.vpn,
                hint: qsTrId("glances.actions.exitNode"),
                run: () => t.setExitNode(p.id),
            }))
    );
}

// Changes only for root or tailscaled's operator: anyone else gets the
// card alone, which says why (a refusal from the menu would show nowhere).
function rows(t, g) {
    const card = { label: qsTrId("glances.actions.peersAndExitNode"), glyph: g.chevronRight, run: openCard };
    if ((t.state !== "running" && t.state !== "stopped") || !t.operator) return [card];
    return [powerRow(t, g)].concat(exitRows(t, g), [card]);
}
