// What plays right now, one entry per thing: the browser tabs that sound, and every other player.
.pragma library

// Chromium names its player after its process: "chromium.instance1234".
function pidOf(dbusName) {
    const match = /\.instance_?(\d+)/.exec(dbusName ?? "");
    return match ? Number(match[1]) : 0;
}

function tabEntry(tab) {
    return {
        key: "tab:" + tab.pid + ":" + tab.id,
        kind: "tab",
        title: tab.title,
        from: tab.site,
        tab: tab,
        player: null,
    }; // i18n: not text
}

// `kindOf(player)`: "ytmusic", "spotify" or "player".
function playerEntry(player, kindOf) {
    return {
        key: "player:" + player.dbusName, // i18n: not text
        kind: kindOf(player),
        title: player.trackTitle || player.identity,
        from: player.identity,
        tab: null,
        player: player,
    };
}

// The tab a browser's player speaks for: the one it names, else any.
function tabOf(player, tabs) {
    const pid = pidOf(player.dbusName);
    const own = pid > 0 ? tabs.filter((t) => t.pid === pid) : [];
    return own.find((t) => player.trackTitle && t.title.includes(player.trackTitle)) ?? own[0] ?? null;
}

// Everything playing. A browser has one player however many tabs sound, so
// its tabs, when it tells them, stand in for it.
function playing(players, tabs, kindOf) {
    const told = players.filter((p) => p.isPlaying && tabOf(p, tabs) === null);
    return tabs
        .filter((t) => t.playing)
        .map(tabEntry)
        .concat(told.map((p) => playerEntry(p, kindOf)));
}

// Where `player`, the one the island shows, plays; paused counts.
function current(player, tabs, kindOf) {
    if (!player) return null;
    const tab = tabOf(player, tabs);
    return tab ? tabEntry(tab) : playerEntry(player, kindOf);
}

// The window of process `pid` that shows `title`, among { pid, title } ones.
function windowOf(windows, pid, title) {
    const own = windows.filter((w) => w.pid === pid);
    return title
        ? (own.find((w) => w.title.startsWith(title)) ?? own.find((w) => w.title.includes(title)) ?? null)
        : null;
}
