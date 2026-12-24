# Chat parts

What the four chat apps share: state, sizes, the island panel, the chat list and the thread.

`chat-model.js` holds pure patches of the chat state. Each app passes its data to
these pieces and adds its own parts.

- [Messaging design](../DESIGN.md): measures and motion.

<!-- pages:start -->

## Small folders

- `frame/`: The island panel, the side rail, the call card, the story wrapper and its handlers.
- `list/`: The chat list, its rows, the switcher and the placeholders.
- `thread/`: The conversation: header, messages, media, reactions and composer.

## Files

- `chat-model.js`: The chat family's state and its pure patches: open a chat, send, receive, react, reply, mark, pin, mute and the toasts they leave, shared by the four apps.
- `chat-spec.js`: The chat family's numbers: panel sizes per app, the list card, rows, bubbles, flat messages, composer, reactions and motion, each tied to its shell source or marked proposed in DESIGN.md.
- `glyphs.js`: The kit's glyphs plus the Material Design Icons the chat screens need (Nerd Font codepoints, proposed for the kit).
- `menus.js`: The right click menus every chat app shares (a chat in the list, a message in the thread) and the patch each item sends.
- `people.js`: Fictional people, groups and helpers the four chat apps share, so the same friends turn up across WhatsApp, Telegram, Slack and Discord (the site is public: no real names, no real brands).

<!-- pages:end -->
