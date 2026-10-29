# Mail

Gmail in the island: read, triage (archive, trash, spam, read and unread,
star, important, labels) and reply (reply, reply all, forward, plain text)
for the Google accounts of GNOME Online Accounts, with banners for new
mail that pass the notification settings and a count on Home's Mail
button. Google accounts only; no composing with attachments, no glance in
the carousel. Super+Shift+M, `isla toggleMail`, or Home's Mail button.

## Pieces

| Piece | Where | Does |
|---|---|---|
| `isla-mail` | `packages/isla-mail` | Rust helper: GOA accounts and tokens over D-Bus, IMAP and SMTP with XOAUTH2, IDLE on each Inbox, the notification rules, a cache of each list's first page, fake mode; JSON lines on stdio (`PROTOCOL.md`) |
| `MailStore` | `shell/apps/mail` | runs the helper, keeps the accounts, the listed box, the open thread and the watched unread; every Mail view reads and acts through it (the contract below) |
| `store/` | `shell/apps/mail/store` | its parts: accounts and boxes, the list (cached page, then fresh), the reader, the optimistic acts with Undo, sending and attachments, demo mode's disguise |
| `MailNotices` | `shell/apps/mail/notify` | the banners: one per `newMail` event, through notify-send |
| `MailView` | `shell/apps/mail/MailView.qml`, `view/` | the island grown into the app (`IslaWindow`), opened through `IslaState.openMail` |
| Mail settings | `shell/apps/settings/pages/mail` | the Settings app's Mail section: the notification mode, the rules, the accounts |
| `isladevmail` | `shell/dev/mail` | dev IPC (`ISLA_DEV=1`): a fake arrival, a forced account state, raw requests, a dump |

`IslaState` holds `mailScreen` (the monitor Mail is open on), `mailRequest`
(what it shows on open: `{account, box, category, query, thread}`, all
optional, consumed by the view) and `mailUnread` (Home's badge, set by the
store). The settings are `IslaSettings`' `mailNotify` and `mailAccount`
(the account the app shows; the first one that works when unset).

## IMAP, not the Gmail API

Isla has no Google OAuth client of its own: like the calendar
(`docs/calendar.md`), it takes short-lived tokens from GOA
(`OAuth2Based.GetAccessToken`). GOA's Google token carries the
`https://mail.google.com/` scope, but the Gmail REST API is disabled in
GNOME's Google Cloud project: `gmail.googleapis.com` answers 403
`accessNotConfigured`. That scope is exactly what IMAP and SMTP accept, so
the helper speaks `imap.gmail.com:993` and `smtp.gmail.com:465` with
`AUTHENTICATE XOAUTH2`. Gmail's IMAP extensions (`X-GM-EXT-1`) give the
rest: thread ids (`X-GM-THRID`), message ids (`X-GM-MSGID`), labels, and
`X-GM-RAW`, Gmail's own search syntax, categories included. Special
mailboxes are found by their SPECIAL-USE attribute, never their names
(they are localized: "[Gmail]/Todos os e-mails").

## Notifications

The user decides which new mail shows a banner (Settings, Mail):

| Mode | Banner for | Home's count |
|---|---|---|
| Off | nothing | 0 |
| Matching rules (default, with one rule: Primary) | new Inbox messages that match any rule | unread Inbox messages that match any rule |
| All new mail | every new Inbox message | every unread Inbox message |

A rule is a category (Any, Primary, Social, Promotions, Updates, Forums),
a From (a name or an address) and an optional Gmail search; its Gmail
query is the AND of the parts set (`category:primary from:(ana@example.com)
has:attachment`), and a rule with nothing set matches every message.
MailStore sends the settings to the helper at its start and on every
change (`notify`); the helper evaluates the rules on Gmail's side
(`UID SEARCH UID n:* X-GM-RAW "..."`) as IDLE reports new messages, and
emits `newMail` for those that pass and `unread` with the watched count.
The island never filters again.

Each banner (`--app-name=Mail`, desktop entry `isla-mail`): the sender's
name as the title, "subject · snippet" as the body, the mail glyph, and
Open (the app on that thread, on the focused monitor), Archive and Mark as
read (acted on at once, no window). They are real banners: Do not disturb
holds them in the history, and demo mode hides them like every real
notification.

## The store

What MailView reads (`import qs.apps.mail`): `available`, `fake`,
`accounts`, `account` (writable: switching loads its boxes and lists its
Inbox, Primary), `boxes` (roles named "Inbox", "Starred", "Important",
"Sent", "Drafts", "Spam", "Trash", "All mail"; labels by their name),
`categories`, `view` (`{box, category, query}`), `threads`, `loading`,
`cached` (the rows are the cached first page, fresh ones loading), `more`,
`error` (a helper error code), `thread` (`{thread, messages}` or null),
`threadLoading`, `watchedUnread`; the signals `toast(text, undo)` and
`sent`.

What it calls: `show(box, category, query)`, `loadMore()`, `open(id)`
(marks the thread read once it shows), `close()`, `act(op, ids, label)`,
`showImages()`, `send(draft, cb)`, `saveAttachment(message, index, cb)`,
`openAttachment(message, index)` (the cache folder, then `ISLA_XDG_OPEN`
or xdg-open), `contacts(query, cb)`, `refresh()`, `openAccounts()` (GNOME
Online Accounts) and `openSettings(screen)`.

Acts are optimistic: the rows change (or leave the listed box, as an
archive leaves the Inbox) before the helper answers, the toast offers Undo
(the rows back and the inverse op), and a failure puts the rows back with
a toast saying why. A `changed` event (IDLE, CONDSTORE) refreshes the open
list and thread quietly. When the helper stops everything clears and
CoreProcess restarts it.

In demo mode the store's accounts, boxes, threads, the open thread and
the suggestions are invented (`store/disguise.js`, stable per real id);
sending is refused ("Not sent: demo mode is on").

## Fake mode

`ISLA_MAIL_FAKE=1` makes the helper answer from `ISLA_MAIL_FIXTURE`
(default its `share/isla-mail/mock.json`): two accounts (a personal Gmail
and a Workspace one), every box, labels, threads over the five categories,
HTML and plain bodies, attachments. Acts and sends change its memory only.
Its dev requests: `fakeArrive {account, from, subject, text, category}`
runs a new Inbox message through the notification rules like a real one,
and `fakeState {account, state}` forces `reauth`, `mailOff` or `offline`.

## Trying it in the sandbox

The sandbox never reaches a real mailbox: it sets `ISLA_MAIL_FAKE=1`
unless started with `--with-real-mail` (`docs/sandbox.md`, "Mail"). Never
act or send against the real account while developing.

```bash
(cd packages/isla-mail && nice cargo build -j4)
nix run .#isla-sandbox -- start ./shell --env ISLA_DEV=1 \
  --env ISLA_MAIL_BIN=$PWD/packages/isla-mail/target/debug/isla-mail \
  --env ISLA_MAIL_FIXTURE=$PWD/packages/isla-mail/fixtures/mock.json
S="isla-sandbox -s /tmp/isla-XXXXXX"
$S qs ipc call isla toggleMail
$S qs ipc call isladevmail dump
$S qs ipc call isladevmail fakeArrive '{"account":"<id>","from":{"name":"Ana","email":"ana@example.com"},"subject":"Hi","text":"Lunch?","category":"primary"}'
```

With the default settings (one rule, Primary) a `promotions` arrival shows
no banner and a `primary` one does; a rule with a From shows a banner for
that sender in any category.
