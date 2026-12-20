pragma Singleton

// Slack's CSS partials (under web/css), in cascade order: the island's look, and Demo mode's blur.
import QtQuick
import Quickshell

// The two lists SlackSources picks from (IslaState.slackRestyle).
Singleton {
    // Demo mode's blur, after everything so it wins (html.isla-demo).
    readonly property list<string> demo: ["css/demo/base.css", "css/demo/sidebar.css", "css/demo/conversation.css", "css/demo/pages.css", "css/demo/overlays.css"]

    // In cascade order: tokens, Slack's own look reset, the components, the
    // pages, the client's surfaces, the conversation, calls, then the
    // island's own parts, focus and motion, then Demo mode's blur last.
    readonly property list<string> island: [
        // system
        "css/system/tokens.css",
        "css/system/base/base.css",
        "css/system/base/slack-status.css",
        "css/system/reset.css",
        // components
        "css/components/buttons.css",
        "css/components/fields/fields.css",
        "css/components/fields/checks-radios.css",
        "css/components/tabs.css",
        "css/components/menus/menus.css",
        "css/components/menus/states.css",
        "css/components/select-lists.css",
        "css/components/overlays.css",
        "css/components/groups.css",
        "css/components/lists.css",
        "css/components/feedback/feedback.css",
        "css/components/feedback/loading.css",
        "css/components/tooltips.css",
        // pages
        "css/pages/headers.css",
        "css/pages/unreads/unreads.css",
        "css/pages/unreads/header-footer.css",
        "css/pages/unreads/empty.css",
        "css/pages/threads/threads.css",
        "css/pages/threads/footer-no-box.css",
        "css/pages/explorer/explorer.css",
        "css/pages/explorer/directories.css",
        "css/pages/explorer/highlights.css",
        "css/pages/search.css",
        "css/pages/details/channel-details/channel-details.css",
        "css/pages/details/channel-details/settings.css",
        "css/pages/details/channel-members/channel-members.css",
        "css/pages/details/channel-members/part-2.css",
        "css/pages/dialogs/dialogs.css",
        "css/pages/dialogs/part-2.css",
        "css/pages/confirm.css",
        "css/pages/details/profile/profile.css",
        "css/pages/details/profile/part-2.css",
        "css/pages/details/profile/emoji-picker.css",
        "css/pages/details/profile-edit.css",
        "css/pages/details/hover-card.css",
        "css/pages/boot.css",
        // client
        "css/client/frame/frame.css",
        "css/client/frame/slack-assistant.css",
        "css/client/tab-rail/tab-rail.css",
        "css/client/tab-rail/with-status-button.css",
        "css/client/sidebar/sidebar.css",
        "css/client/sidebar/card-filter.css",
        "css/client/sidebar/counts-list.css",
        "css/client/activity/activity.css",
        "css/client/activity/rows.css",
        "css/client/activity/part-3.css",
        "css/client/later.css",
        "css/client/card/files.css",
        "css/client/card/filters.css",
        // conversation
        "css/conversation/conversation.css",
        "css/conversation/messages/messages.css",
        "css/conversation/messages/count-never-shrinks.css",
        "css/conversation/reactions.css",
        "css/conversation/attachments/attachments.css",
        "css/conversation/attachments/part-2.css",
        "css/conversation/message-actions.css",
        "css/conversation/composer/composer.css",
        "css/conversation/composer/part-2.css",
        "css/conversation/uploads.css",
        "css/conversation/autocomplete/autocomplete.css",
        "css/conversation/autocomplete/lit-pointer-keyboard.css",
        "css/conversation/emoji-picker/emoji-picker.css",
        "css/conversation/emoji-picker/part-2.css",
        "css/conversation/emoji-tabs.css",
        // sheets
        "css/client/thread-sheet.css",
        "css/client/switcher/switcher.css",
        "css/client/switcher/part-2.css",
        // calls
        "css/calls/huddle/huddle.css",
        "css/calls/huddle/part-2.css",
        "css/calls/huddle-controls.css",
        "css/calls/invite/invite.css",
        "css/calls/invite/buttons-tall-sharing.css",
        "css/calls/window/window.css",
        "css/calls/window/speaking-tile-s.css",
        // island
        "css/client/island.css",
        "css/client/recents.css",
        "css/client/status-menu/status-menu.css",
        "css/client/status-menu/part-2.css",
        // last
        "css/system/focus.css",
        "css/system/motion/motion.css",
        "css/system/motion/part-2.css",
        "css/system/motion/part-3.css",
        // demo mode
        "css/demo/base.css",
        "css/demo/sidebar.css",
        "css/demo/conversation.css",
        "css/demo/pages.css",
        "css/demo/overlays.css"
    ]
}
