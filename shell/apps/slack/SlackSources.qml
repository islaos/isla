pragma Singleton

// Slack's injected partials (under web/): the island's look, or Slack as it ships.
import QtQuick
import Quickshell
import qs.services.state

// Two sets of partials for Slack.qml, picked by the look (Slack.restyled).
//
// The island's look restyles the client into the island's black and the
// script reshapes it (the folding sidebar card, the Home / DMs / Activity
// tabs and the workspace switcher on it, recent conversations in the
// header while folded, the thread as a sheet, the status menu behind the
// avatar, the shared zoom keys and scrollbars).
//
// Slack as it ships keeps only what the island itself reads or drives:
// the counts and workspaces for the pill and the rail, the mouse's side
// buttons, the workspace keys, huddles, zoom, the column fix that keeps a
// thread beside the conversation, and Demo mode's blur.
Singleton {
    readonly property list<string> styles: IslaState.appsRestyle.slack ? SlackStyles.island : SlackStyles.demo
    readonly property list<string> scripts: IslaState.appsRestyle.slack ? islaScripts : plainScripts

    readonly property list<string> islaScripts: [
        "js/core.js",
        "js/teams.js",
        "js/input/nav.js",
        "js/drawer.js",
        "js/recents/list.js",
        "js/recents/bar.js",
        "js/status-menu/rows.js",
        "js/status-menu/enhance.js",
        "js/avatar.js",
        "js/conversation.js",
        // layout
        "js/layout/columns.js",
        // perf
        "js/perf/sheets/parse.js",
        "js/perf/sheets/prune.js",
        "js/perf/selectors.js",
        // motion
        "js/motion/anchor.js",
        "js/motion/overlays.js",
        // calls
        "js/calls/huddle-read/find.js",
        "js/calls/huddle-read/state.js",
        "js/calls/huddle/session.js",
        "js/calls/huddle/invites.js",
        "js/calls/huddle/observers.js",
        "js/calls/fake-dom.js",
        "js/calls/fake.js",
        // health
        "js/health/hooks.js",
        "js/health/check.js",
        "js/sync.js",
        "js/input/keys.js",
        "/apps/web/js/zoom.js",
        "/apps/web/js/scrollbars.js",
        "js/start.js"
    ]

    readonly property list<string> plainScripts: [
        "js/core.js",
        "js/teams.js",
        "js/input/nav.js",
        "js/layout/columns.js",
        "js/calls/huddle-read/find.js",
        "js/calls/huddle-read/state.js",
        "js/calls/huddle/session.js",
        "js/calls/huddle/invites.js",
        "js/calls/huddle/observers.js",
        "js/calls/fake-dom.js",
        "js/calls/fake.js",
        "js/plain/watch.js",
        "/apps/web/js/zoom.js",
        "js/plain/start.js"
    ]
}
