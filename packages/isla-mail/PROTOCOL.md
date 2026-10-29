# isla-mail protocol

JSON lines over stdio, like isla-calendar. The island (`shell/apps/mail`)
writes one request per line to the helper's stdin; the helper writes replies,
parts and events, one per line, to stdout. Logs go to stderr. Times are Unix
milliseconds.

```
request  {"id": 7, "cmd": "list", "account": "account_1", "box": "inbox", "category": "primary"}
part     {"id": 7, "part": {"threads": [...], "cursor": "20391", "more": true, "cached": true}}
reply    {"id": 7, "ok": true, "result": {...}}
error    {"id": 7, "ok": false, "error": "reauth", "message": "..."}
event    {"event": "newMail", "account": "account_1", ...}
```

Replies can arrive in any order (every request runs on its own thread). A
`part` comes before its request's reply. At start the helper emits
`{"event": "ready", "version": "0.1.0", "fake": false}`. The island finds the
binary as `ISLA_MAIL_BIN`, else `isla-mail` on PATH.

Error codes (`error`): `reauth` (GOA needs a new sign in, or IMAP or SMTP
refused a freshly renewed token), `mailOff` (Mail is off for the account in
GOA, `MailDisabled`), `offline` (no connection, or it dropped), `notFound`,
`invalid` (bad request fields), `imap` (the server said no, or anything
else), `smtp` (the server refused the message), `goa` (GOA D-Bus failure).

## Why IMAP

GOA's Google token carries `https://mail.google.com/`, but the Gmail REST API
is disabled in GNOME's Google Cloud project (403 `accessNotConfigured`), so the
helper speaks IMAP (`imap.gmail.com:993`) and SMTP (`smtp.gmail.com:465`), both
over TLS with SASL XOAUTH2 (`user={email}\x01auth=Bearer {token}\x01\x01`).
Gmail's extensions carry the rest: `X-GM-THRID` (threads), `X-GM-MSGID`
(message ids), `X-GM-LABELS` (labels, `\Inbox`, `\Important`) and
`X-GM-RAW` (Gmail search syntax, categories included). Special mailboxes are
found by their SPECIAL-USE attributes (`\All \Sent \Drafts \Junk \Trash
\Flagged \Important`), since Gmail localizes their names.

Tokens come from GOA (`OAuth2Based.GetAccessToken`) and are reused until a
minute before they expire. A sign in refused for its credentials
(`[AUTHENTICATIONFAILED]`) is retried once after
`Account.EnsureCredentials` and a fresh token; a second refusal is `reauth`.
Any other refusal at sign in (`[UNAVAILABLE]`, too many connections, a
`BYE`) is `imap`, and no new sign in is tried for 5 s, doubling up to
2 minutes while it lasts. An account has at most 8 connections at once
(the watcher's included): requests wait for a free one, and a list's
snippet helpers only take free ones. Connections use TCP keepalive.
Reading never marks anything read (`EXAMINE`, `BODY.PEEK`).

## Data

Account (one GOA Google account):

```
{"id": "account_1791308889_0",          // GOA account id
 "email": "you@work.example",            // PresentationIdentity
 "kind": "workspace",                     // "google" (gmail.com, googlemail.com) or "workspace"
 "mailEnabled": true,                     // GOA MailDisabled == false
 "attention": false,                      // GOA AttentionNeeded
 "state": "ok",                           // ok | reauth | mailOff | offline | error
 "reason": "",                            // why, for reauth / offline / error
 "syncedAt": 1791000000000}               // last good contact with the server, 0 if none
```

Box (a mailbox the island lists):

```
{"id": "inbox", "account": "account_1", "name": "Inbox",
 "role": "inbox",                         // inbox starred important sent drafts spam trash all, or "label"
 "unread": 41, "total": 7286}             // messages (STATUS UNSEEN, MESSAGES)
```

Role boxes use the role as id; user labels are `"label:<name>"` with the
name decoded (`"label:Clients/Harbor"`). Inbox categories are not boxes:
they are `list`'s `category` (`primary social promotions updates forums`,
or `""`). Primary searches as `category:personal`, which also matches when
the account has the inbox tabs off.

Person: `{"name": "Ana Lee", "email": "ana@x.example"}`; the account's own
address shows as `{"name": "me", ...}` in a row's `people`.

Thread (a row of the list; `id` is the X-GM-THRID in decimal):

```
{"id": "1790000000000000100", "account": "account_1",
 "subject": "Sunday dinner",              // the oldest listed message's
 "snippet": "Lovely, the table is set",   // the newest listed message's first words
 "people": [Person],                      // senders, newest first, 3 at most
 "count": 4,                              // its messages in this box (matching the search)
 "unread": true, "starred": false, "important": true,
 "attachments": false,                    // any non-inline attachment
 "date": 1793291735612,                   // newest listed message
 "labels": ["Family"],                    // user labels
 "category": "primary"}                   // the listed category, "" when not listed by one
```

Message (`id` is the X-GM-MSGID in decimal):

```
{"id": "1790000000000000101", "thread": "1790000000000000100", "account": "account_1",
 "from": Person, "to": [Person], "cc": [Person], "replyTo": [Person],
 "date": 1793291735612, "subject": "Sunday dinner",
 "unread": true, "starred": false, "snippet": "...",
 "text": "...",                           // the plain body; from the HTML when there is no text part
 "html": "...",                           // sanitized (see HTML), "" if none
 "remoteImages": true,                    // remote images were removed
 "attachments": [{"index": 0, "name": "itinerary.pdf", "mime": "application/pdf",
                  "size": 48213, "inline": false}],
 "unsubscribe": "https://..."}            // List-Unsubscribe's https address, or ""
```

### HTML

The helper sanitizes with ammonia: no scripts, event handlers, forms,
frames or objects; `style` elements and attributes and the old layout
attributes stay. `cid:` images become `data:` URIs from the message's own
parts, up to 512 KiB each and 1.2 MiB together (Chromium refuses a page
over 2 MB); a bigger one stays an attachment (`inline: false`). Other
`data:` URIs stay on images only. Unless the request says `images: true`,
remote `img` sources go, and in style elements and attributes (as ammonia
outputs them, entities decoded) every `url()` that is not `data:` is
emptied, `image-set()` emptied, `@import` (any case) disabled, and a value
with a CSS escape (a backslash) dropped whole; `remoteImages` is true when
anything was taken out. Links keep `http`, `https` and `mailto`, with
`rel="noopener noreferrer"`. The view adds its own CSP.

## Requests

| cmd | args | result |
|---|---|---|
| `accounts` | | `[Account]`, GOA read again |
| `openPanel` | `account` (optional GOA id) | `{}`; spawns `gnome-control-center online-accounts [id]` detached with `XDG_CURRENT_DESKTOP=GNOME` |
| `boxes` | `account` | `{"boxes": [Box], "categories": {"primary": n, "social": n, "promotions": n, "updates": n, "forums": n}}`, the categories' counts being unread INBOX messages |
| `list` | `account`, `box`, `category` (`""` for none), `query` (Gmail search syntax, may be `""`), `limit` (default 50), `cursor` (`""` for the first page) | `{"threads": [Thread], "cursor": "...", "more": bool}`; see "List" |
| `thread` | `account`, `thread` (the thread id; `id` is the request's own), `images` (bool) | `{"thread": Thread, "messages": [Message]}`, oldest first, from All Mail (else Trash, else Spam); never marks read |
| `act` | `account`, `threads` ([id]), `op`, `label` (for `label` and `unlabel`), `inbox` (optional bool, for `untrash` and `notSpam`) | `{}`, then an `unread` event; see "Acts" |
| `send` | `account`, `mode` (`reply`, `replyAll`, `forward`), `source` (the message id answered or forwarded), `to`, `cc`, `bcc` ([Person] or strings like `Ana <a@x.example>`), `subject` (`""`: `Re:`/`Fwd:` and the source's), `text` | `{}`, then `changed` for `sent` and `all`; see "Send" |
| `attachment` | `account`, `message`, `index`, `dir` (optional) | `{"path": "..."}`; saved under a free name (`report (1).pdf`) in `dir`, else `ISLA_MAIL_DOWNLOADS`, else XDG Downloads (`xdg-user-dir DOWNLOAD`, else `~/Downloads`); new folders mode 0700, the file 0600. At start the helper deletes files older than a day under `$XDG_CACHE_HOME/isla/mail-attachments`, where the island saves the attachments it opens |
| `contacts` | `account`, `query` | `[Person]`, 8 at most: the addresses of the newest 300 messages of Sent and of INBOX (read once, kept until `refresh`) matching by name or address, most seen first |
| `notify` | `mode` (`off`, `rules`, `all`), `rules` ([Rule]) | `{}`; replaces the notification settings, then `unread` for every account. Until the first `notify`, the mode is `off` |
| `refresh` | `account` (optional) | `{}`; GOA read again (`accounts` if anything changed), the account's mailboxes and contacts forgotten, then `unread` and `changed` with every box id for each account |

### List

A page is threads, not messages. The helper searches the box (`UID SEARCH`,
with `X-GM-RAW` for the category and the query), reads the thread of the
matching UIDs newest first until it has `limit + 1` threads, then fetches
every matching message of those threads, so `count` and `unread` cover the
whole thread in the box. Threads are ordered by their newest message.
`cursor` is the newest UID of the first thread left out: the next page
reads below it, and leaves out any thread whose newest message is above it
(it was on an earlier page). The page's newest messages give the snippets
(their MIME headers and first 8 KiB, fetched on a few sessions at once),
and one more search marks the threads with attachments.

The first page of each box and category with an empty query is kept under
`$XDG_CACHE_HOME/isla/mail/<account>/` (folders mode 0700). When a copy
exists, it is sent first as a `part` with the reply's shape plus
`"cached": true`; the reply follows with the fresh page.

### Acts

Every message of each thread changes wherever it is (All Mail, Trash,
Spam), like Gmail's own buttons:

| op | IMAP |
|---|---|
| `archive` / `unarchive` | `UID STORE -/+X-GM-LABELS (\Inbox)` |
| `read` / `unread` | `UID STORE +/-FLAGS (\Seen)` |
| `star` / `unstar` | `UID STORE +/-FLAGS (\Flagged)` |
| `important` / `notImportant` | `UID STORE +/-X-GM-LABELS (\Important)` |
| `label` / `unlabel` | `UID STORE +/-X-GM-LABELS ("<label>")` (a new label is created) |
| `trash` / `spam` | `UID MOVE` to the `\Trash` / `\Junk` mailbox from the others; the X-GM-MSGIDs that had `\Inbox` are remembered (in memory) |
| `untrash` / `notSpam` | `UID MOVE` from `\Trash` / `\Junk` to All Mail, then `+X-GM-LABELS (\Inbox)` on the messages the optional `inbox` arg says: `true` all, `false` none, absent the ones remembered at trash or spam time |

### Send

The message is text/plain, from the account's address. A reply quotes the
source under `On {date}, {name <email>} wrote:` (each line behind `> `); a
forward puts the source under `---------- Forwarded message ---------` with
its From, Date, Subject and To, and carries its non-inline attachments.
`In-Reply-To` is the source's Message-ID and `References` its References
plus its Message-ID. Gmail files the sent copy itself and threads it.

### Rules

Rule: `{"category": "" | "primary" | ..., "from": "" (a name or an address), "query": "" (any Gmail search)}`.
A rule's Gmail search is the AND of its non-empty parts
(`category:personal from:(ana@x.example) has:attachment`); an all-empty rule
matches every message.

## Events

| event | fields | when |
|---|---|---|
| `ready` | `version`, `fake` | start |
| `accounts` | `accounts` ([Account]) | GOA changed (an account added or removed, Mail switched, a sign in needed) or an account's state changed (offline, back, refused) |
| `newMail` | `account`, `message` (`{id, thread, from: Person, subject, snippet, date}`), `rule` (the first matching rule's index, -1 in mode `all`) | a new unread INBOX message that passes the notification settings |
| `unread` | `account`, `watched`, `inbox` | after a watcher (re)connects, after every INBOX change, after `act` and `notify`: `inbox` is the unread INBOX messages, `watched` those the settings watch (all of them for `all`, any rule's for `rules`, 0 for `off`) |
| `changed` | `account`, `boxes` ([box id]) | the INBOX changed on the server (`["inbox"]`), a message was sent, or `refresh` |

### Watchers

Each account with Mail on has a watcher: its own connection, `EXAMINE
INBOX`, then `IDLE`, re-issued every 5 minutes so a connection lost in a
suspend is found soon. On any change it searches the UIDs above the last
one it knew. A message counts as new only when unread, never announced
before (the last 500 X-GM-MSGIDs), and with an INTERNALDATE after the
previous check less 2 minutes: Gmail gives a message put back in the
INBOX (undo archive, untrash, another client) a new UID but keeps its
date. For mode `rules` it runs each rule's search over the new UIDs
(`UID SEARCH UID <new> X-GM-RAW "<rule>"`), so Gmail itself decides what a
rule matches, and each new message gets the first rule that matched. A
message no rule matched is searched again twice, 5 s apart, since Gmail's
search may not see it yet. Then `unread` (one search per count: `UNSEEN`,
and `is:unread ((rule 1) OR (rule 2) ...)` for the rules) and `changed`. A
lost connection marks the account `offline` and reconnects after 5 s,
doubling up to 5 minutes; a refused token marks it `reauth`. When the
account goes or Mail is turned off for it, the watcher ends with an
`unread` of 0 and 0.

## Fake mode

`ISLA_MAIL_FAKE=1` runs with no D-Bus and no network, from a fixture
(`ISLA_MAIL_FIXTURE`, default the packaged `share/isla-mail/mock.json`, in
the source tree `fixtures/mock.json`): two accounts (a gmail.com one and a
workspace one), user labels, and threads whose messages say how many
minutes `ago` they arrived (placed back from now) with their people, text,
HTML (a newsletter with remote images, a receipt with a `cid:` logo),
attachments (bytes optional, base64 `data`), and flags. A message from the
account itself is filed in Sent. Every request answers from in-memory
state: acts apply (`untrash` and `notSpam` keep the labels the thread had, the Inbox included, unless `inbox` says otherwise), `send` adds a Sent message to the source's thread,
`attachment` writes the fixture's bytes (or a small stand-in) to `dir`,
else `ISLA_MAIL_DOWNLOADS`, else `/tmp/isla-mail-downloads` (never the real
Downloads). HTML goes through the real sanitizer. `list` and the rules
understand a subset of Gmail search: `from:`, `to:`, `subject:`,
`is:unread|read|starred|important`, `category:` (`personal` is `primary`),
`has:attachment`, `in:<box>`, `label:`, bare words and quoted phrases, each
negated by a leading `-`, all ANDed.

Extra requests, fake mode only:

| cmd | args | does |
|---|---|---|
| `fakeArrive` | `account`, `from` (Person), `subject`, `text`, `category` (default `primary`) | adds an unread INBOX message in a new thread and runs it through the notification settings: `newMail` when it passes, then `changed` (`inbox`, `all`) and `unread`; replies `{"id", "thread", "rule"}` (`rule` null when it did not pass) |
| `fakeState` | `account`, `state` (`ok reauth mailOff offline error`) | forces the account's state, emits `accounts`; requests on it then fail with that code |
| `fakeDelay` | `ms` | delays every following reply by `ms`, and makes `list`'s first pages send a `cached` part first |
