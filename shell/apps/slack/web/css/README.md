# Slack stylesheets

The CSS partials of Slack's island look, plus Demo mode's blur.

They are joined into one stylesheet in the order `SlackStyles.qml` lists, so later partials win. Rules use the custom properties of `system/tokens.css`, not raw colors. A costly selector slows every hover, so read the selector rules in the guide before adding one.

- [`docs/slack`](../../../../../docs/slack/README.md)

<!-- pages:start -->

## Modules

- [`client/`](client/README.md): Styles for the frame around Slack's conversation: top bar, tab rail, sidebar card, switcher, thread sheet and status menu.
- [`pages/`](pages/README.md): Styles for Slack's whole pages and dialogs, such as search, threads, unreads and profiles.

## Small folders

- `calls/`: Huddles: the header button and bar, the invite and the huddle window.
- `components/`: Slack's shared widgets: buttons, fields, tabs, menus, overlays, lists, feedback and tooltips.
- `conversation/`: The conversation pane: header, messages, composer, reactions, uploads and pickers.
- `demo/`: Demo mode's blur, the only partials also loaded in Slack's own look.
- `system/`: Tokens, base type and Slack's own tokens, reset, focus and motion.

<!-- pages:end -->
