# Messaging

WhatsApp, Slack, Discord and Telegram in the island, drawn as one family:
the same panel, list card, chat row, bubble or flat message, composer,
reactions, hover toolbar, typing dots, switcher, call card and
placeholders, with each app's own parts on top (Slack's workspace,
channels and threads; Discord's servers, channels, members and voice;
WhatsApp's status and calls; Telegram's folders, channels and Saved
Messages). Every name and message is fictional.

## Stories

| Title | Stories |
|---|---|
| `Apps/WhatsApp` | Open, Chat list, Conversation, Group, Typing, Reply, Hover toolbar, Reactions, Search, Unread filter, Switcher, Folded, Empty, Nothing found, Loading, Call, Status, Status viewer, Calls, Right click chat, Right click message, Flow, Interactive |
| `Apps/Slack` | Open, Channel, Workspace, Direct message, Typing, Thread open, Hover toolbar, Reactions, Folded section, Huddle, Search, Empty channel, Loading, Right click channel, Right click message, Flow, Interactive |
| `Apps/Discord` | Open, Channel, Servers, Typing, Reply, Hover toolbar, Reactions, Voice sidebar, Voice stage, Voice muted, Voice before join, Members hidden, Folded category, Search, Empty channel, Loading, Right click channel, Right click message, Flow, Interactive |
| `Apps/Telegram` | Open, Chat list, Conversation, Group, Channel, Saved messages, Typing, Reply, Voice composer, Reactions, Work folder, Search, Switcher, Empty, Nothing found, Loading, Call, Right click chat, Right click message, Flow, Interactive |

Each `Flow` runs on the story clock: open the app, open a chat, reply,
watch the other side type and answer, react, go back. Discord's flow also
joins the voice lounge. `Interactive` takes the mouse and the keyboard:
`Ctrl K` the switcher, arrows and `Enter` in the list, `Esc` peels one
layer at a time (switcher, reply quote, thread, call, status update,
chat), right
click on a chat or a message for its menu.

## Layout

```
messaging/
  parts/
    chat-spec.js     every number below, in one place
    chat-model.js    the chat state: open, send, react, reply, mute, archive
    glyphs.js menus.js people.js
    frame/           Panel (island + page), Rail, CallCard, ChatStory, chat-act
    list/            ChatList, ChatRow, NavRow/NavList, Switcher, Placeholders
    thread/          Thread, Message, Media, Reactions, HoverBar, Typing,
                     ChatHeader, Composer
  whatsapp/ slack/ discord/ telegram/   each app: data, page, stories
                     (WhatsAppTabs: status and calls; DiscordSide and
                     DiscordVoice; SlackSidebar and SlackThread)
```

## Spec

Sources are `shell/` paths. "slack-final" is the approved mock
(`mocks/slack-final/SPEC.md`). "Proposed" is new here. The numbers live
in `parts/chat-spec.js`.

### Panel

| What | Value | Source |
|---|---|---|
| WhatsApp page | 900 x 620, min width 760 | `shell/apps/whatsapp/WhatsAppView.qml:12-14` |
| Telegram page | 960 x 660, min width 760 | `shell/apps/telegram/TelegramView.qml:12-14` |
| Discord page | 1100 x 720, min width 940 | `shell/apps/discord/DiscordView.qml:12-14` |
| Slack page | 1208 x 766 (1160 x 766 plus a 48 rail) | slack-final; today `shell/apps/slack/SlackView.qml:27-30` is 1180 x 780, min 860 |
| Slack rail | icon 34 + 14 | `shell/apps/slack/SlackView.qml:23`, `:30` |
| Page inset in the island | 10 | `shell/apps/web/WebAppView.qml:41` |
| Page radius | 28 | `shell/apps/web/WebAppView.qml:63` |
| Page zoom | max(minWidth / baseWidth, outputHeight / 1440) | `shell/apps/web/WebAppView.qml:30` |
| Esc | stays with the page | `shell/apps/web/WebAppView.qml:18-21` |
| Stories' zoom | 1 (WhatsApp, Telegram), 0.88 (Discord), 0.8 (Slack) | proposed, so the panel fits a 1440 x 900 canvas |
| Card radius inside the page | 22 | proposed |
| Card gap | 6 (8 in Slack) | proposed (slack-final for Slack) |
| Region reveal delays | list 120, chat 170, extra column 220 ms | proposed |

### List

| What | Value | Source |
|---|---|---|
| List width | WhatsApp 276, Telegram 300, Discord channels 232 (+ rail 72), Slack 280 | proposed (slack-final for Slack) |
| Row | 64 high, avatar 44, pad 10, gap 12, radius 16 | proposed |
| Row text | title 15, preview 13, time 12 | proposed |
| Unread badge | 20 high, pad 0 5, radius 10, accent, 11 bold, tabular | `shell/apps/whatsapp/web/css/header.css:43` |
| Badge in Slack | 18 high, radius 9 | `shell/apps/slack/web/css/client/island.css:111` |
| Muted badge | `fill` with `inkDim` text | `shell/apps/slack/web/css/client/island.css:142` |
| Nav row (Slack, Discord) | 28 high, radius 8, caps section titles | proposed |
| Folder chips (Telegram, WhatsApp) | scroll sideways, 28 px fade at the end | proposed |
| WhatsApp tab bar | 52 high at the list card's foot: Chats, Status, Calls with their badges | proposed |
| Status ring | 2.5 px, one arc per update with 10 degree gaps, accent while new, `inkFaint` once seen | proposed |
| Status viewer | one bar per update, 5 s each on the story clock, `scrim` gradients top and bottom | proposed |

### Thread

| What | Value | Source |
|---|---|---|
| Incoming bubble | `raised` | `shell/apps/whatsapp/web/css/palette.css:137` |
| Outgoing bubble | `accentTint` | proposed: the shell uses `--isla-bubble-out` (`palette.css:135`), which the Storybook tokens do not carry |
| Bubble | radius 18, tail corner 6, pad 7 12, 14 / 20, meta 11, max 68 % | proposed |
| Flat message (Slack, Discord) | avatar 36 radius 10 (Discord 40 round), sender 15 bold, text 15 / 1.45, pad 7 20 7 18 | slack-final |
| Composer | 44 high, radius 22, buttons 34, text 14 | proposed (Telegram's 20 and Discord's 18 round to half the height) |
| Reactions | 24 high, radius 12, 12 px; own reaction in `accentTint` | proposed |
| Reaction pop | scale 0.6, 1.12, 1 over 320 ms | slack-final |
| Hover toolbar | `overlay`, radius 14, buttons 30 radius 10, pad 3 | proposed |

### Motion (story time)

| What | Value | Source |
|---|---|---|
| A sent message | rises 8 px and fades in over 220 ms, `ease.outCubic` | proposed |
| Typing dots | 1.2 s cycle | proposed |
| Reply quote | slides in over 180 ms | proposed |
| Folded section | 240 ms | proposed |
| Discord member list | width tween 200 ms, then the column reveals from the right | proposed |
| Discord speaking ring | 3 px `success` ring while the voice level passes 0.7, and always on the loudest | proposed |

## Changes from today's Isla

- One family. Today each app is its own web client recoloured by
  `palette.css`. Here the four share row height, badge, bubble, composer,
  reactions and menus, so moving between them does not change the hand.
- Mentions get their own `@` disc on the row instead of a number only.
- Read ticks are timed on the story clock (sent, delivered, read) instead
  of flipping at once.
- A hover toolbar and the reaction pop in all four apps (only Slack has
  one today).
- `Esc` peels one layer at a time inside the page, matching
  `WebAppView.qml:18-21`, and only the last `Esc` closes the app.
- The `Ctrl K` switcher also forwards a message.
- Loading shows placeholders shaped like the real rows and messages, not
  a spinner.
- Archive and delete show an undo toast.
- Calls open in a card inside the panel. WhatsApp Web's real call is a
  420 x 640 popup window; the card keeps it in the island.
- WhatsApp status and calls are reachable from a tab bar at the list
  card's foot: today the nav rail is hidden by the Isla CSS, so neither
  can be opened. A watched update keeps its row until the viewer closes,
  so focus and Esc stay put.
- Slack's workspace rail sits inside the page (slack-final), and its size
  moves from 1180 x 780 to 1208 x 766.
- Telegram's composer radius 20 becomes 22 (half its height); channels
  show a Mute bar in place of the composer.
- Discord gets a speaking ring, a voice stage and a voice panel above the
  user panel; deafen also mutes.
- Folder and filter chips scroll with a fade instead of being clipped.

## Kit candidates

Ready to move to `kit/` once a second screen needs them:

- `ChatRow` (avatar, title, preview, time, badge, mention disc, muted)
- `NavRow` / `NavList` (foldable sections with caps titles and actions)
- `Rail` (icon column with a selection pill and unread dot)
- `Switcher` (`Ctrl K` palette, also a picker)
- `Composer` (boxed or bare, reply quote, voice mode)
- `Reactions` and `HoverBar`
- `TypingDots`
- `CallCard`
- `Media` (image, file, voice note, link card)
- `Placeholders` (rows and messages shaped like the real content)
- `Chips` (scrolling filter chips with counts)
- `chatFlow` (a scripted history helper for flow stories)

## Unsettled

- Emoji items in the reaction menu sit on a different indent from glyph
  items (the kit `ContextMenu` pads emoji labels differently).
- Discord's user panel truncates longer names at this width.
- WhatsApp's status and calls tabs have no counterpart in today's Isla,
  so their look is a proposal only; the tab bar could instead be a slim
  rail on the left like WhatsApp Web's.
- The kit has no status or call direction glyphs: the tabs borrow
  `recordCircle`, and call arrows use MDI arrow codepoints directly.
