# Mail views

The Mail app's screens: the box pane, the conversation list, the reader and the reply composer.

Start at `MailFrame` for the layout and `MailState` for what the user is doing. The views read `MailStore` for data, and triage goes through `MailTriage`. HTML bodies are untrusted: they load in a web view with JavaScript off and a content security policy.

<!-- pages:start -->

## Small folders

- `boxes/`: The left pane: account switcher, boxes, labels and the account problem note.
- `compose/`: The reply composer: recipients, subject, body and the draft it starts from.
- `kit/`: Avatar, buttons, key hints, empty state, skeleton and glyphs of the mail views.
- `list/`: The conversation list: search, head line and rows.
- `reader/`: The open conversation: action bar, messages, their bodies and attachments.

## Files

- `MailFoot.qml`: The app's 30 px foot: the account (or, after g, the boxes its next key opens) and the keys of what is on screen: the list, the reader or the composer.
- `MailFrame.qml`: The app's frame: boxes, the list and, while a conversation is open, the reader sliding in as the boxes fold to a rail; the foot under them.
- `MailKeys.qml`: The mail app's keyboard, Gmail's keys: j k move, Enter or o open, u back, e # ! s, Shift+U, r a f, z undo, / search, g then i inbox, Esc layering.
- `MailReplies.qml`: The reply side of the mail view: the draft being written, kept per thread, sent or discarded.
- `MailState.qml`: What the mail view holds beyond the store: the list cursor, the open thread, the reply draft, the search and the triage actions on them.
- `MailToast.qml`: The mail app's toast: 36 high, radius 18, over the foot; 2.6 s, or 6 s with Undo (also z while it shows).
- `MailTriage.qml`: The triage actions of the mail view: archive, trash, star, unread, box changes, search and links.
- `mail-format.js`: Words the mail views show: people's names and initials, list and message dates (Qt's locale formats), sizes, a hue per person.

<!-- pages:end -->
