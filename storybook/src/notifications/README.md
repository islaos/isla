# Notifications

A notification's whole life in the island. It arrives as a glance that
grows out of the resting pill and stacks over the ones before it. A
press opens the banner, which can expand into the conversation, act or
reply inline. It times out on its own. The history panel keeps
everything grouped by conversation, with Do not disturb, row menus and
Clear all with Undo. Every sender, channel and message is fictional.

## Stories

| Title | Stories |
|---|---|
| `Notifications/Banner` | Glance, Glance stacked, Glance held, Rest, Rest do not disturb, Banner, Banner hover, App actions, Long collapsed, Expanded, Expanded thread, Reply empty, Reply typed, Reply sending, Reply sent, Reply failed, Quick actions |
| `Notifications/History` | Panel, Conversation open, All read, Do not disturb, Long day, Row menu, Cleared, Caught up |
| `Notifications/Flows` | Arrive and timeout, Reply from the banner, Stack of three, Clear all and undo, Do not disturb quiet, Interactive |

The flows run on the story clock (`useHistory`, `stateAt`), never on
wall time:

- A glance's 5 s ring and a sent reply's auto close are deadlines in the
  model (`viewAt`), and `timelineOf` turns each one into a real history
  change. That way springs and reveals see the fold at its instant.

`Interactive` takes the pointer and the keyboard:

- The four buttons under the stage send notes.
- Hover holds a glance. A press opens it.
- Right click opens the quick actions.
- In the reply field, `Enter` sends and `Esc` backs out one layer.
- The clock pill opens the panel.

## Layout

```
notifications/
  data/notes.js         fictional apps and notes, threads, "2 min" words
  data/notif-model.js   notifSpec (every number below), state, sizes, timeline
  banner/               NoteFace, NoteGlance + StackPeek, Banner, ReplyField
  history/              HistoryPanel, NoteRow (NoteGroup), notes-menu
  notif-act.js          what each press does, as patches on the story history
  NotifStage.jsx        island + layers + toast + menu; NotifStory, notifScript
  stories/              Banner, History, Flows
```

## Spec

Paths are under `shell/`. A value that has no line cited is proposed.

| Part | Value | Source |
|---|---|---|
| Rest pill | 32 tall, radius 16, the clock | the island's rest size, as in storybook `pill/` |
| Glance | 56 tall, radius 26, padding 0 16 0 10, gap 12, picture 36 | `glances/notification/NotificationRow.qml:8, 32-33` |
| Glance dwell | 5 s ring in the app's tone | `glances/notification/NotificationRow.qml:12, 127` |
| Glance width | measured from the text, at most 300 for the body, plus a 24 count chip | proposed |
| Stack peek | up to 2 layers, each 14 px narrower each side and 5 px lower | proposed |
| Banner | 440 wide, padding 14, radius 30 | `notifications/NotificationView.qml:16-17, 34, 43-44` |
| Banner content | picture 40, text 12 from it, lines of 17, 2 lines collapsed, 6 expanded | `notifications/NotificationView.qml:16-17, 37`; 6 lines proposed |
| Banner actions | 30 tall, gap 10, at most 3 including Reply, sharing the row | `notifications/NotificationView.qml:17` |
| Thread lines | 17 tall, one per earlier message, 4 above the body | proposed |
| Reply field | 36 tall, radius 18, text 13 | `notifications/ReplyField.qml:14, 30, 71` |
| Reply timing | sending 0.9 s, then "Sent" holds 0.7 s before the banner closes | `notifications/ReplyField.qml:185-186, 195` |
| Reply send button | 28 circle inside the field: send, check when sent, reload when failed | proposed |
| History panel | 420 wide, radius 34, padding 14 12 12, height capped at 600 | `notifications/screen/NotificationsView.qml:12, 90-92`; cap proposed |
| Panel head | 48: a 40 disc, title 16 bold, summary line, DND and Close | proposed |
| Row | 52 tall, radius 18, picture 36, title 14 bold, body 12.5 | `notifications/screen/NoticeRow.qml:7, 74, 139` |
| Group | open: 52 + 40 per message + 6; closed: 52 + a 6 px peek strip | proposed |
| Section label | 30 tall (Pending, Earlier) | proposed |
| Foot | 40: Mark all as read (quiet) and Clear all (secondary) | proposed |
| Empty | 196 tall, the kit EmptyState | proposed |
| Toast | kit Toast: dwell 2.6 s, 5.6 s with Undo | `kit/feedback/Toast.jsx` (`control/parts/CardToast.qml`) |
| Reveals | the island body crossfades with scale 0.96 to 1; rest 60 ms, glance 80 ms and banner or panel 120 ms after the size starts | proposed |

`notifications.spec.json` was not written: `notifSpec` in
`data/notif-model.js` is the one source.

## Changes from today's Isla

- **Hover holds the glance.** Today the ring runs regardless. With the
  pointer or keyboard focus on the glance, the ring stops and dims. A
  long message never races its timer.
- **Stacking.** Today a new note replaces the glance. Here the older ones
  stay as up to two peeking layers under the island, with a +N count, so
  a burst of three reads as three.
- **Expand into the conversation.** The banner's chevron grows the body
  to 6 lines and lists the earlier messages from the same sender above
  it. You can answer with context without opening the app.
- **A send button in the reply field.** Today only `Enter` sends.
  - The 28 px button shows the state: Sending, then a check for Sent.
  - On failure, the field rings in the danger color and the button
    turns to reload. The draft is kept.
- **Quick actions on right click.** The glance, banner and rows share one
  menu: Reply, Mark as read or unread, Mute the app for 1 hour, the
  app's notification settings, and Dismiss.
- **History grouped by conversation.** Messages from one thread fold
  into one row with a count. A press opens every message as a 40 px line,
  and each line opens its own banner.
- **Do not disturb in the panel head.** It is a lit toggle with a note
  under the head ("New ones wait here without a sound"). While it is on,
  arrivals skip the glance and the rest pill shows a bell-off mark.
- **Clear all undoes instead of asking.** Today Clear history asks first
  in a confirm bar (`NotificationsView.qml:18, 36`). Here it clears at
  once and the toast offers Undo for 5.6 s. It is one step instead of
  two, and still recoverable. Dismissing a row or a group works the
  same way.
- **The rest pill opens the panel.** A press on the clock shows the
  history. This is proposed: today the panel opens from IPC and the
  control center.
- **Mark all as read** sits beside Clear all, and is disabled when
  nothing is pending.

## Kit candidates

- `NoteFace`: an avatar with an app mark in the corner.
- `ReplyField`: an inline field with send status. Chat composers could
  share it.
- `StackPeek`: layered edges under an island body.
