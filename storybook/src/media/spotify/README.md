# Spotify stories

The stories of Isla's Spotify client: glance, player, browse and lyrics.

`spotify-model.js` holds the state and the island's size per view, and
`SpotifyStage.jsx` draws it in one island. Each view names the QML file it ports.

- [Media design](../DESIGN.md): story list and measures.

<!-- pages:start -->

## Small folders

- `browse/`: Search, the library, the drill pages and the mini player.
- `glance/`: The song on the resting island.
- `lyrics/`: The synced lyrics view.
- `player/`: The now playing view, its volume and the idle state.
- `stories/`: The Spotify stories.

## Files

- `FlyingCover.jsx`: The one cover the island draws (view/FlyingCover.qml): it flies between the glance, the player, the mini player and the lyrics header on one spring (0.46 / 0.82), and a new track crossfades in from scale 1.08.
- `SpotifyStage.jsx`: Isla Spotify in one island: the glance, the player, browse and lyrics sized by PillMotion's springs from one history, the cover that flies between them, the row menu and the toasts; plus the story wrapper.
- `spotify-act.js`: The Interactive stories' handlers for Isla Spotify, built over useHistory's `send`: playback, seeking, the views, browse's search, tabs and drills, the queue and the right click menu.
- `spotify-menu.js`: The right click menus on Spotify rows (a song, an album or playlist, an artist), each item's effect as a state patch, and the toast patch they share.
- `spotify-model.js`: Isla Spotify's state in story time: the island's size per view, where the flying cover sits in each, the playhead, and the base state every story patches.

<!-- pages:end -->
