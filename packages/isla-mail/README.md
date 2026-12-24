# isla-mail

The Rust process behind Mail: Gmail over IMAP and SMTP, and the notification rules.

It reads one JSON request per line from stdin and writes replies and events to stdout, each request on its own thread. Each account with Mail on has a watcher that waits on the inbox with IMAP IDLE. Gmail itself runs the rules' searches, which decide what gets announced. The first page of each box is cached and sent ahead of the fresh list. With `ISLA_MAIL_FAKE=1` a fixture answers instead.

- Requests, events and why IMAP rather than the Gmail API: [`PROTOCOL.md`](PROTOCOL.md)
- The screens: [`shell/apps/mail`](../../shell/apps/mail/README.md)
- Mail as a whole: [`docs/mail`](../../docs/mail/README.md)

<!-- pages:start -->

## Small folders

- `fixtures/`: `mock.json`, the data fake mode answers from.
- `src/fake/`: Fake mode (PROTOCOL.md, "Fake mode"): answers every request from a fixture, with no D-Bus and no network; acts and sends change its in-memory state, and `fakeArrive` goes through the notification rules.
- `src/goa/`: GNOME Online Accounts over the session bus: the Google accounts (ObjectManager), their access tokens (OAuth2Based) and credential checks (Account.EnsureCredentials).
- `src/imap/`: Gmail over IMAP: a session signed in with XOAUTH2 (one retry with a renewed token, then `reauth`), and the errors as protocol failures.
- `src/mime/`: Messages in and out: a raw RFC 5322 message parsed into the protocol's `Message` (parse), its HTML sanitized (html), replies and forwards built (compose).
- `src/model/`: The data the helper reports (PROTOCOL.md, "Data"): accounts, boxes, people, threads and messages, with the protocol's camelCase names.
- `src/real/`: Real mode's shared state: GOA's Google accounts and the state each one is in, every account's mailboxes, the notification settings and the contacts seen; and running work on an account's IMAP session, which keeps the account's state current.
- `src/rules/`: The notification settings (`notify`): a mode and rules, each rule a Gmail search; their composition into the queries both modes run.
- `src/threads/`: Messages grouped into list rows (one per Gmail thread, newest first) and the list's paging, shared by real and fake mode.

## Files

- `default.nix`: isla-mail: the mail helper of the Isla island shell (shell/apps/mail): Gmail over IMAP and SMTP with GNOME Online Accounts' tokens.
- `src/files.rs`: `attachment`'s file: saved under a name nothing else holds, readable by the user alone, in the asked folder, else `ISLA_MAIL_DOWNLOADS`, else XDG Downloads; and the opened attachments' cache cleaned.
- `src/main.rs`: isla-mail: the mail helper of the Isla island shell.
- `src/panel.rs`: `openPanel`: GNOME's Online Accounts panel, detached, optionally on one account.
- `src/proto.rs`: The wire: one JSON object per line on stdout, shared by every thread.
- `src/smtp.rs`: `send`'s transport: smtp.gmail.com:465 (implicit TLS) with XOAUTH2, one retry with a renewed token, then `reauth`.

<!-- pages:end -->
