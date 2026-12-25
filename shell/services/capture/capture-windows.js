// Reads `hyprctl` monitors, clients and the active window into the windows on one monitor, topmost first, in layer coordinates.
.pragma library

// `out` is the JSON Capture's command prints; null when it does not parse
// or the monitor is unknown.
function parse(out, screenName) {
    let all = null;
    try {
        all = JSON.parse(out);
    } catch (e) {}
    const m = all ? all.monitors.find((x) => x.name === screenName) : null;
    if (!m) return null;
    const ws = [m.activeWorkspace?.id, m.specialWorkspace?.id].filter((id) => id);
    const rect = (c) => Qt.rect(c.at[0] - m.x, c.at[1] - m.y, c.size[0], c.size[1]);
    const shown = all.clients.filter((c) => c.mapped && !c.hidden && ws.includes(c.workspace?.id));
    shown.sort(
        (a, b) =>
            (b.workspace.id < 0) - (a.workspace.id < 0) ||
            b.fullscreen - a.fullscreen ||
            b.floating - a.floating ||
            a.focusHistoryID - b.focusHistoryID
    );
    const act = shown.find((c) => c.address === all.active?.address);
    return {
        windows: shown.map(rect),
        active: act ? rect(act) : Qt.rect(0, 0, 0, 0),
    };
}
