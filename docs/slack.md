# Slack in Isla

Slack runs as the island's web app (`shell/apps/slack/Slack.qml`, on the
shared base in `shell/apps/web/`). Isla never removes Slack's own
stylesheets or rebuilds its client: it injects one stylesheet and one script
over the page Slack ships, which restyle it into the island's look and add
the island's parts (the folding sidebar card, recents in the top bar, the
status menu behind the avatar, the thread sheet, huddles in the pill).

## How the restyle is organized

Both halves are partial files under `shell/apps/slack/web/`, listed in order
in the `styles:` and `scripts:` lists of `Slack.qml` (one entry per line,
grouped under `// folder` comments). `WebSources` reads them, joins them in
that order and watches them: an edited partial applies live, without a
reload.

### CSS (`web/css/`)

Joined into one `<style id="isla-css">`, injected last on the page, so it
wins over Slack's rules; every rule sits under `html.isla-client` and uses
`!important` where Slack's specificity needs it. Later partials win, so the
list order is the cascade:

|Folder|What|
|---|---|
|`system/tokens.css`|the token contract: the Dark theme's color tokens as defaults, then radii, spacing, shadows and rings built from the tokens, motion curves and times (`--isla-*`)|
|`system/base.css`|sign-in pages, type, and Slack's own design tokens mapped to Isla's|
|`components/`|Slack's shared widgets as Isla's: buttons, fields, tabs, menus, overlays, lists|
|`pages/`|whole Slack pages and dialogs (preferences, directories, search...)|
|`client/`|the client's frame: top bar, tab rail, sidebar card, Activity, the switcher, the thread sheet, the island's own parts, the status menu|
|`conversation/`|the conversation pane: header, messages, composer|
|`calls/`|huddles inside the page|
|`system/focus.css`, `system/motion.css`|last: one focus ring and thin scrollbars, then every transition and the overlay enter and exit motion|

Rules use only the custom properties of `system/tokens.css`, never raw
colors: the theme's tokens (`--isla-sheet`, `--isla-raised`,
`--isla-overlay`, `--isla-selected`, `--isla-ink-dim`, `--isla-fill`,
`--isla-accent`, `--isla-ink-on-accent`, `--isla-success-fill`...,
`docs/themes.md` lists them all) and the derived `--isla-r-*`,
`--isla-shadow-*`, `--isla-t-*`, `--isla-ease`. `PagePalette.qml` pushes the
active theme's tokens after the stylesheet (`<style id="isla-css">` then
`<style id="isla-colors">`), so the defaults in `tokens.css` only show
until it arrives. Hooks are Slack's BEM-like structural classes (`.p-*` for
parts of pages, `.c-*` for components), `data-qa` attributes and roles.
Hashed class names (`foo__AbC12`) are a last resort, and then only as
`[class*="foo__"]`. Isla's own elements and classes start with `isla-`.

The roles, as the island uses them: the page and the open conversation
on `--isla-sheet`; the sidebar card, the thread sheet, the composer and
inset groups on `--isla-raised`; menus, modals, popovers, toasts and the
message toolbar on `--isla-overlay` with a shadow (`--isla-shadow-*`, the
theme's `--isla-shadow` color and an `--isla-line` ring); fields and groups
inside an overlay on `--isla-raised`; tooltips inverse on `--isla-tip`. A
selected row is `--isla-selected` with its text one level up (Slack's
`--dt_color-content-sec` and `-ter` set to ink and dim on it); sidebar rows
read `--isla-ink-dim`, unread ones ink. Faint text is AA on bare surfaces
only, so placeholders on fills and text on accent tints read dim, and
danger text on its own tint mixes toward ink. Solid fills hover and press
by mixing toward the ink on them (`color-mix(in srgb, var(--isla-accent)
88%, var(--isla-ink-on-accent))`, 82% pressed), never with `filter`.

### Light and dark

Isla's palette drives Slack in both modes, live: `base.css` maps Slack's
design tokens on `<html>` and on Slack's theme root whichever theme class it
carries (`.sk-client-theme--dark` or `--light`), and a theme switch only
swaps `<style id="isla-colors">`, without a reload. Slack's own preference is
never touched (it stays dark). What Slack styles by its own per-theme rules
outside its tokens (the workflow composer's border, a few icons) follows
its theme class, so `syncScheme` in `js/sync.js` swaps that class on `<body>` to match
`--isla-scheme` on every sync: a restyle in place, no reload and no flash,
and Slack never stores it.

Not restyled, they show Slack's own look: cross-origin iframes (app and
OAuth modals, embedded previews), canvases, code block syntax colors, the
PDF and image viewers, and huddle camera tiles (dark in every theme, their
name chips black with white ink). The sign-in, workspace picker and
redirect pages (`html:not(.isla-client)`) stay white in both modes: right in
Light, a white flash before the client in Dark.

### JS (`web/js/`)

The script partials are the statements of one function: `WebSources` wraps
them all in one arrow function, so they share its scope. `core.js` comes
first and declares what the others use: `root` (`<html>`), `state` (from
`window.__islaState`, set by `Slack.qml` before the script runs),
`cleanups` (teardown run when the script runs again), `listen`, and finders
for Slack's parts (`client()`, `sidebar()`, `topNav()`...). `start.js`
comes last: the first sync and `window.__isla`, the page API the shell calls
through `runJavaScript`. Partials in between own one feature each (drawer,
recents, status menu, history, teams, sync, keys); features with several
files get a folder (`motion/`, `calls/`, `health/`).

The page reports to the shell through console messages starting with
`isla:` (`isla:teams:<json>`, `isla:folded:N`, `isla:huddle:<json>`...);
`Slack.qml`'s `onPageMessage` routes them. Anything else the page logs
stays out of the shell's log.

### Replies from banners

A Slack banner has Reply: the island answers the message without opening
Slack. Slack's browser notification carries no conversation, only a tag
(`tag_<ts>` for a message, `tag_<id>` for a followed thread's reply) and a
click handler, so `SlackReply.qml`'s `capture` script, run in the page from
its first frame, wraps `WebSocket` and remembers, for each `message` and
`desktop_notification` event on Slack's real-time socket, its workspace
(the socket's `gateway_server`), channel and thread, keyed by the event's
ts and id. `PageNotifier` asks `window.__islaReply.target(tag)` for each
notification and passes the answer as the `x-isla-reply` hint.

Sending is `window.__islaReply.send(target, text, id)`: `chat.postMessage`
on the workspace's API host with the page's own token and cookie (as Slack
Web posts; `_x_gantry=true` makes Slack answer the page's origin), with
`thread_ts` for a thread. It reports `isla:reply:<id>:ok` or `:fail`, which
`PageReplies` (the web app's replier in `NotificationCenter`) hands back to
the banner. The token never leaves the page.

A notification whose event the script did not see (huddles, reminders,
Slack's system alerts) has no target, and its banner no Reply.

### `ISLA_SLACK_DEV`

With `ISLA_SLACK_DEV=1` in the shell's environment, `state.dev` is true in
the page script. Development-only features check it and do nothing
otherwise: the selector health check below and the huddle test mode.

## Selector health check

Slack ships new builds often and renames classes now and then; a renamed
hook silently drops part of the restyle. The health check (`web/js/health/`,
dev only) catches that early.

- Boot hooks: a curated list in `health/hooks.js` (`HEALTH_BOOT`) that must
  match once the client has rendered: the client root, top bar, workspace,
  tab rail and its active tab, Home tab, workspace switcher, user button,
  sidebar and its rows, the primary view and its header, and, while a
  conversation is open (`/client/<team>/<C|D|G id>`), the message pane,
  message list, composer and its editor.
- Stylesheet hooks: every hook our CSS uses, read at run time off the
  injected `<style id="isla-css">` text: each `.p-*` and `.c-*` class,
  `[data-qa...]` value and `[class*="..."]` prefix in a selector, as a
  selector of its own. `isla-*` classes, pseudo-classes and at-rules are
  left out. An edited partial is picked up on the next check. Custom
  properties (`--isla-*`, Slack's `--dt_color-*`) and Slack's theme classes
  are not hooks: the theme tokens' names do not enter the check.

Once the client shows, the check waits 10 s for its first render to settle,
checks the boot hooks, and again 5 s later; a hook missing both times is
reported once, as one console line the shell logs:

```
  WARN qml: Slack health: hooks missing {"missing":[".p-tab_rail"]}
```

Nothing is logged while every boot hook matches. Then, every 30 s, it
records which stylesheet hooks have matched at least once, with one
`querySelector` per hook not seen yet (about 1 ms for the whole set); a
seen hook is never queried again. There is no observer and no work at all
without `ISLA_SLACK_DEV=1`.

### Running it

1. Start a sandbox with Slack signed in, the flag and DevTools (see
   `docs/sandbox.md`; `ISLA_*` variables of the caller pass through):

   ```bash
   ISLA_SLACK_DEV=1 nix run .#isla-sandbox -- start ./shell --with-logins --devtools 9333
   ```

2. Open Slack in the island and wait about 15 s. A `Slack health:` line in
   `$DIR/quickshell.log` (the sandbox dir) names any boot hook that is
   gone; no line means the boot set is fine.
3. Visit the surfaces to check (a conversation, a thread, menus, dialogs,
   search, Activity, a huddle), then in DevTools (`http://127.0.0.1:9333`,
   the Slack page, Console) run:

   ```js
   window.__isla.health()
   // {boot: {missing: []}, seen: 75, unseen: [".c-menu", ".c-reaction", ...]}
   ```

   `boot.missing` is the boot hooks that miss on the page as it stands now
   (conversation hooks only while one is open); `seen` counts the
   stylesheet hooks that have matched this session; `unseen` lists the
   rest. A hook still unseen after visiting the surface it styles is
   renamed or gone: find what Slack uses now (DevTools' Elements panel) and
   update the partials that use it, and `HEALTH_BOOT` if it is there.

Without the flag, `window.__isla.health` does not exist.
