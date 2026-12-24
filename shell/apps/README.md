# Apps

The full apps that open inside the island, one folder each.

An app keeps its singleton (its data and actions) and its view at the root of its folder, and the parts in subfolders. Apps that wrap a website build on `web/`; what other apps share belongs in `ui/` or `services/`, not in one of the apps. The exceptions today: `files/` and `viewer/` use each other, `settings/` hosts pages of `mail/`, and `web/` opens the picker of `files/`.

<!-- pages:start -->

## Modules

- [`calendar/`](calendar/README.md): The calendar app, over the `isla-calendar` process.
- [`files/`](files/README.md): The file manager and file picker, called the Desk in the code.
- [`mail/`](mail/README.md): The mail app, over the `isla-mail` process.
- [`settings/`](settings/README.md): The Settings app: a sidebar of sections and the page of the chosen one, inside the island.
- [`slack/`](slack/README.md): Slack's website, restyled to look like the island.
- [`spotify/`](spotify/README.md): The Spotify app: library, search, player and lyrics.
- [`viewer/`](viewer/README.md): The viewer for pictures and videos, with paging through the file's folder.
- [`web/`](web/README.md): The base shared by the apps that wrap a website.
- [`whatsapp/`](whatsapp/README.md): WhatsApp's website, restyled to look like the island.
- [`ytmusic/`](ytmusic/README.md): YouTube Music's website, restyled to look like the island.

## Small folders

- `discord/`: Discord's web app, restyled to look like the island.
- `telegram/`: Telegram Web, restyled to look like the island.

<!-- pages:end -->
