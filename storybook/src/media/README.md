# Media

The island's two music players, Spotify and YouTube Music, each drawn as its own family.

- **Spotify**, Isla's native client, ported view for view: glance,
  player, browse, lyrics, and one cover that flies between them.
- **YouTube Music**, rebuilt as a native island window instead of the
  web page Isla embeds today.

Every artist, album, song and lyric is fictional. Every cover is drawn
generatively (`parts/Cover.jsx`), never real album art.

Each player has its own model, handlers and stage in its folder, over the shared
catalog in `data/` and pieces in `parts/`.

- [Design](DESIGN.md): stories and keys, spec tables, changes from the shell.

<!-- pages:start -->

## Modules

- [`spotify/`](spotify/README.md): The stories of Isla's Spotify client: glance, player, browse and lyrics.

## Small folders

- `data/`: The fictional music catalog and its lyrics.
- `parts/`: Pieces both players share: covers, track rows, scrubber, transport and chips.
- `ytmusic/`: The YouTube Music window in the island, its pages and stories.

<!-- pages:end -->
