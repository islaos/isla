# Notifications

A notification's whole life in the island: glance, banner, reply and history.

It arrives as a glance that
grows out of the resting pill and stacks over the ones before it. A
press opens the banner, which can expand into the conversation, act or
reply inline. It times out on its own. The history panel keeps
everything grouped by conversation, with Do not disturb, row menus and
Clear all with Undo. Every sender, channel and message is fictional.

`data/` holds the state and what shows at each instant of story time,
and `NotifStage.jsx` draws it on the island. Deadlines such as a glance's timeout
become history steps, never wall clock timers.

- [Design](DESIGN.md): stories and keys, spec tables, changes from the shell.

<!-- pages:start -->

## Small folders

- `banner/`: The arriving glance, the banner and its reply field.
- `data/`: Fictional notes, their state, sizes and timeline.
- `history/`: The history panel, its rows and the right click menu.
- `stage/`: The layers the stage puts on the island.
- `stories/`: The Banner, History and Flows stories.

## Files

- `NotifStage.jsx`: Notifications on the island: the resting pill, the arriving glance with its stack, the banner and the history panel crossfading as the island springs between them, plus toasts, the quick actions menu, the story wrapper and script helpers.
- `notif-act.js`: The Interactive stories' handlers over useHistory's `send`: a note arriving, the glance held and opened, the banner's expand, actions and reply, the panel with Do not disturb, groups, dismiss and clear all with undo, and the quick actions menu.

<!-- pages:end -->
