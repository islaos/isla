# Messaging

WhatsApp, Slack, Discord and Telegram in the island, drawn as one family:
the same panel, list card, chat row, bubble or flat message, composer,
reactions, hover toolbar, typing dots, switcher, call card and
placeholders, with each app's own parts on top (Slack's workspace,
channels and threads; Discord's servers, channels, members and voice;
WhatsApp's status and calls; Telegram's folders, channels and Saved Messages).

Every name and message is fictional.

Each app folder holds its fictional data, its page and its stories, over the
shared pieces in `parts/`. The numbers live in `parts/chat-spec.js`.

- [Design](DESIGN.md): stories and keys, spec tables, changes from the shell.

<!-- pages:start -->

## Modules

- [`parts/`](parts/README.md): What the four chat apps share: state, sizes, the island panel, the chat list and the thread.

## Small folders

- `discord/`: Discord's page, side columns, voice and stories.
- `slack/`: Slack's page, sidebar, thread and stories.
- `telegram/`: Telegram's page and stories.
- `whatsapp/`: WhatsApp's page, its status and calls tabs, and stories.

<!-- pages:end -->
