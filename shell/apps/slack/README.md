# Slack

Slack's website, restyled to look like the island.

`Slack.qml` is the singleton: one page, shared by every monitor, built on the web apps base. The injected script reports counts, workspaces and huddles through console messages that start with `isla:`, and `SlackView` draws the window and the workspace rail from them. With the restyle off, Slack keeps its own look and `SlackSources` injects only what the island itself needs.

- How the restyle is organized, its rules and the selector health check: [`docs/slack`](../../../docs/slack/README.md)
- The shared base: [`web/`](../web/README.md)

<!-- pages:start -->

## Modules

- [`web/`](web/README.md): The stylesheet and script partials Isla injects into Slack's page.

## Small folders

- `calls/`: The huddle pieces the island's call views share, and the missed huddle banner.
- `page/`: Applies the page script's console messages to the app.

## Files

- `Slack.qml`: Slack service: the web client as the island's web app, its hosts, counts, workspaces and saved state.
- `SlackCalls.qml`: Slack huddles for the island: the live huddle and the incoming invite the page script reports, and its controls.
- `SlackLinks.qml`: Slack links: the web client's page for a slack:// deep link or a Slack web link.
- `SlackPage.qml`: Slack page helpers: the scripts run around the client's loads, and readers for its title, workspaces and notifications.
- `SlackReply.qml`: Slack replies from a banner: the page script that finds what a notification answers and posts the reply.
- `SlackSources.qml`: Slack's injected partials (under web/): the island's look, or Slack as it ships.
- `SlackStyles.qml`: Slack's CSS partials (under web/css), in cascade order: the island's look, and Demo mode's blur.
- `SlackView.qml`: Slack activity: the island grows into a zoomable window hosting the shared Slack page, with its workspace rail.
- `TeamButton.qml`: One workspace on the Slack view's rail: its icon or initials, a ring when open, a mention badge or unread dot.
- `TeamRail.qml`: The Slack view's workspace rail: one button per signed-in workspace (Slack.teams), a click switches.

<!-- pages:end -->
