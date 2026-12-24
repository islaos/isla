# Slack page script

The script that reshapes Slack's client and reports to the island.

The partials are the statements of one function, so they share its scope. `core.js` comes first and declares the shared state and finders, and `start.js` runs the first sync and sets `window.__isla`, the API the shell calls. A run is disposed before the next, so register teardown in `cleanups`.

- [`docs/slack`](../../../../../docs/slack/README.md)

<!-- pages:start -->

## Small folders

- `calls/`: Reads Slack's huddle UI, reports it and presses its controls; fake huddles in dev.
- `health/`: Dev only check that the Slack selectors the restyle relies on still match.
- `input/`: Keys and mouse Back and Forward.
- `layout/`: Fixes Slack's column widths so a side view keeps the conversation.
- `motion/`: Places menus by their control and animates overlays.
- `perf/`: Makes Slack's and Isla's stylesheets cheaper to match.
- `plain/`: Counts and start-up when Slack keeps its own look.
- `recents/`: Recent conversations in the top bar while the sidebar is folded.
- `status-menu/`: Island rows added to Slack's user menu.

## Files

- `avatar.js`: The top bar avatar: your picture and presence, and Slack's user menu placed under it.
- `conversation.js`: The conversation's live parts: new reactions pop, the open thread is tagged, autocompletes sit over the composer.
- `core.js`: Slack's page script setup: previous run, shared state, icons, Slack's parts.
- `drawer.js`: The sidebar drawer: folding it away, the island's top bar buttons and their tooltip.
- `start.js`: Start-up: the first sync and the window.__isla API the shell calls.
- `sync.js`: Keeping up with Slack's renders: the sync pass, its schedule, the observer, and Slack's theme class following the island's mode.
- `teams.js`: Slack's signed-in workspaces: read off its workspace rail, reported and switched.

<!-- pages:end -->
