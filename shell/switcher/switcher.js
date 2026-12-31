// The window switcher's pure parts: which windows it lists, their groups per workspace, and where a thumbnail sits in the strip.
.pragma library

// A thumbnail's width and the gaps of the strip (HANDOFF "Slice 10").
var thumbWidth = 200;
var thumbGap = 8;
var groupGap = 16;

// The special workspace Super+D sends windows to (host config's
// hypr-minimize-toggle).
var minimized = "special:minimized";

function isMinimized(t) {
    return t.workspace.name === minimized;
}

// A window the switcher lists: one on a regular workspace, or minimized.
// Other special workspaces (scratchpads) stay out, and so does the
// floating camera, always on screen.
function switchable(t) {
    return t !== null && t.title !== "Isla camera" && t.workspace !== null && (t.workspace.id > 0 || isMinimized(t)); // i18n: not text
}

// The Tab order from windows sorted most recent first: the minimized
// ones go last, keeping their own recency order.
function tabOrder(sorted) {
    return sorted.filter((t) => !isMinimized(t)).concat(sorted.filter(isMinimized));
}

// A group's label: "Workspace 3", or "Minimized".
function label(ws) {
    return ws.name === minimized
        ? qsTrId("switcher.switcher.minimized")
        : qsTrId("switcher.switcher.workspace").arg(ws.name);
}

// The first selection: the window after the focused one (`delta` 1) or
// before it (-1) in `list`. The focused window need not come first: a
// minimized one goes last, one on a scratchpad is not listed. With no
// focused window in the list, the first window (next) or the last (prev).
function firstPick(list, focused, delta) {
    var n = list.length;
    var at = list.indexOf(focused);
    if (at < 0) return delta > 0 ? 0 : n - 1;
    return (at + delta + n) % n;
}

// The workspace of the group holding window `index`, or null.
function workspaceOf(groups, index) {
    for (var i = 0; i < groups.length; i++) {
        if (
            groups[i].items.some(function (item) {
                return item.index === index;
            })
        )
            return groups[i].workspace;
    }
    return null;
}

// Groups per workspace, most recent first: a group takes the place of its
// most recent window, and its windows keep their recency order. Each item
// carries its index in `windows`, the Tab order.
function groups(windows) {
    var byId = {};
    var out = [];
    for (var i = 0; i < windows.length; i++) {
        var t = windows[i];
        if (!t || !t.workspace) continue;
        var ws = t.workspace;
        var g = byId[ws.id];
        if (!g) {
            g = {
                workspace: ws,
                items: [],
            };
            byId[ws.id] = g;
            out.push(g);
        }
        g.items.push({
            window: t,
            index: i,
        });
    }
    return out;
}

function groupWidth(g) {
    return g.items.length * (thumbWidth + thumbGap) - thumbGap;
}

// The strip's full width.
function stripWidth(groups) {
    var w = 0;
    for (var i = 0; i < groups.length; i++) w += groupWidth(groups[i]) + (i > 0 ? groupGap : 0);
    return w;
}

// The left edge, in the strip, of the thumbnail of window `index`.
function offsetOf(groups, index) {
    var x = 0;
    for (var i = 0; i < groups.length; i++) {
        var items = groups[i].items;
        for (var k = 0; k < items.length; k++) {
            if (items[k].index === index) return x + k * (thumbWidth + thumbGap);
        }
        x += groupWidth(groups[i]) + groupGap;
    }
    return 0;
}

// The strip's scroll that shows the thumbnail at `left` while moving as
// little as possible from `scroll`, within the strip's ends.
function follow(scroll, left, view, full) {
    var s = scroll;
    if (left < s) s = left;
    else if (left + thumbWidth > s + view) s = left + thumbWidth - view;
    return Math.max(0, Math.min(s, Math.max(0, full - view)));
}
