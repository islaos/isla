# Mail

The mail app, over the `isla-mail` process.

- `MailStore` is the singleton every Mail view reads and acts through. It runs the helper and holds the accounts, the listed box and the open conversation.
- `MailView` is the app on one monitor. Its `MailState` holds the list cursor, the open conversation and the reply draft.

The helper evaluates the notification rules, so the island does not filter new mail again. Never act or send on a real account while developing: use fake mode.

- Pieces, the store's contract, notification rules and fake mode: [`docs/mail`](../../../docs/mail/README.md)
- The process behind it: [`packages/isla-mail/PROTOCOL.md`](../../../packages/isla-mail/PROTOCOL.md)

<!-- pages:start -->

## Modules

- [`view/`](view/README.md): The Mail app's screens: the box pane, the conversation list, the reader and the reply composer.

## Small folders

- `helper/`: The `isla-mail` process, which does not run while Mail is off.
- `notify/`: The new mail banners, with Open, Archive and Mark as read.
- `store/`: The parts of `MailStore`: accounts, list, reader, optimistic acts, sending and demo mode's disguise.

## Files

- `MailStore.qml`: Mail's data service: runs isla-mail, keeps the accounts, the listed box, the open thread and the watched unread, and acts, sends and saves through it.
- `MailView.qml`: Isla's mail app: the island grown to 1040x680 with the boxes, the conversation list, the reader with its reply composer, Gmail's keys and toasts with Undo.

<!-- pages:end -->
