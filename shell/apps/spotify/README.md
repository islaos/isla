# Spotify

The Spotify app: library, search, player and lyrics.

`Spotify.qml` is the singleton and the only interface the views use; `SpotifyServices.qml` builds its parts from `service/`. `SpotifyView.qml` lays out the presentations in the island and draws one cover that moves between them.

Spotify is polled only while something holds it. A surface that shows Spotify data holds it with `kit/ActiveHold`, or it shows stale state. `ISLA_SPOTIFY_MOCK=1` swaps the network for the mock in `dev/`.

- Playback clock and lyrics: [`docs/sandbox.md`](../../../docs/sandbox.md#spotifys-playback-and-lyrics)
- The C++ modules it loads: [`packages/isla-native`](../../../packages/isla-native/README.md)

<!-- pages:start -->

## Modules

- [`browse/`](browse/README.md): The search field, the tabs and the one list of pages the Spotify app browses and drills into.
- [`dev/`](dev/README.md): The Spotify mock backend, the dev IPC, the floating harness and the sign-in tests.
- [`player/`](player/README.md): The full player of the Spotify app and the mini player it folds into.
- [`service/`](service/README.md): The parts behind the `Spotify` singleton: sign-in, the Web API, playback, the library, the queue and lyrics.

## Small folders

- `devices/`: The device drawer: the Spotify Connect devices, moving playback and "Always play on Isla".
- `kit/`: Small parts shared by the Spotify views, and the hold that keeps polling on.
- `lyrics/`: The lyrics view and the current lyric line for the player and other surfaces.
- `setup/`: The setup card, and the Python helper that signs in with PKCE and is the only writer of the token file.
- `view/`: What `SpotifyView` lays out: the presentations, the flying cover, its aura and the keyboard model.

## Files

- `Icons.qml`: Nerd Font glyphs for the Spotify views.
- `Spotify.qml`: Spotify service: the one interface the views use; sign-in, Web API, playback and library live in service/.
- `SpotifyActivity.qml`: The Spotify app as an island activity: the view, open on one output, plus the dev hook while the mock backend runs.
- `SpotifyServices.qml`: The Spotify service's parts and what ties them together: polling holders, sign-out, the mock account switch.
- `SpotifyView.qml`: Spotify inside the island: the setup, player, browse, lyrics and shortcut presentations, one flying cover, the aura and the key model.

<!-- pages:end -->
