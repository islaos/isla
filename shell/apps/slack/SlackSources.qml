pragma Singleton

// Slack's injected partials (under web/): the island's look, or Slack as it ships.
import QtQuick
import Quickshell
import qs.services.state

// Two sets of partials for Slack.qml, picked by IslaState.slackRestyle.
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
    readonly property list<string> styles: IslaState.slackRestyle ? islaStyles : demoStyles
    readonly property list<string> scripts: IslaState.slackRestyle ? islaScripts : plainScripts

    // Demo mode's blur, after everything so it wins (html.isla-demo).
    readonly property list<string> demoStyles: ["css/demo/base.css", "css/demo/sidebar.css", "css/demo/conversation.css", "css/demo/pages.css", "css/demo/overlays.css"]

    // In cascade order: tokens, Slack's own look reset, the components, the
    // pages, the client's surfaces, the conversation, calls, then the
    // island's own parts, focus and motion, then Demo mode's blur last.
    readonly property list<string> islaStyles: [
        // system
        "css/system/tokens.css",
        "css/system/base.css",
        "css/system/reset.css",
        // components
        "css/components/buttons.css",
        "css/components/fields.css",
        "css/components/tabs.css",
        "css/components/menus.css",
        "css/components/select-lists.css",
        "css/components/overlays.css",
        "css/components/groups.css",
        "css/components/lists.css",
        "css/components/feedback.css",
        "css/components/tooltips.css",
        // pages
        "css/pages/headers.css",
        "css/pages/unreads.css",
        "css/pages/threads.css",
        "css/pages/explorer.css",
        "css/pages/search.css",
        "css/pages/details/channel-details.css",
        "css/pages/details/channel-members.css",
        "css/pages/dialogs.css",
        "css/pages/confirm.css",
        "css/pages/details/profile.css",
        "css/pages/details/profile-edit.css",
        "css/pages/details/hover-card.css",
        "css/pages/boot.css",
        // client
        "css/client/frame.css",
        "css/client/tab-rail.css",
        "css/client/sidebar.css",
        "css/client/activity.css",
        "css/client/later.css",
        "css/client/card/files.css",
        "css/client/card/filters.css",
        // conversation
        "css/conversation/conversation.css",
        "css/conversation/messages.css",
        "css/conversation/reactions.css",
        "css/conversation/attachments.css",
        "css/conversation/message-actions.css",
        "css/conversation/composer.css",
        "css/conversation/uploads.css",
        "css/conversation/autocomplete.css",
        "css/conversation/emoji-picker.css",
        "css/conversation/emoji-tabs.css",
        // sheets
        "css/client/thread-sheet.css",
        "css/client/switcher.css",
        // calls
        "css/calls/huddle.css",
        "css/calls/huddle-controls.css",
        "css/calls/invite.css",
        "css/calls/window.css",
        // island
        "css/client/island.css",
        "css/client/recents.css",
        "css/client/status-menu.css",
        // last
        "css/system/focus.css",
        "css/system/motion.css",
        // demo mode
        "css/demo/base.css",
        "css/demo/sidebar.css",
        "css/demo/conversation.css",
        "css/demo/pages.css",
        "css/demo/overlays.css"
    ]

    readonly property list<string> islaScripts: [
        "js/core.js",
        "js/teams.js",
        "js/input/nav.js",
        "js/drawer.js",
        "js/recents.js",
        "js/status-menu.js",
        "js/avatar.js",
        "js/conversation.js",
        // layout
        "js/layout/columns.js",
        // perf
        "js/perf/sheets.js",
        "js/perf/selectors.js",
        // motion
        "js/motion/anchor.js",
        "js/motion/overlays.js",
        // calls
        "js/calls/huddle-read.js",
        "js/calls/huddle.js",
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
        "js/calls/huddle-read.js",
        "js/calls/huddle.js",
        "js/calls/fake-dom.js",
        "js/calls/fake.js",
        "js/plain/watch.js",
        "/apps/web/js/zoom.js",
        "js/plain/start.js"
    ]
}
