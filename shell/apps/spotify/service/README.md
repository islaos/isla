# Spotify service

The parts behind the `Spotify` singleton: sign-in, the Web API, playback, the library, the queue and lyrics.

Views never reach in here; they go through [`Spotify.qml`](../Spotify.qml), and `SpotifyServices.qml` beside it wires the parts. Every Web API request goes through `SpotifyApi.qml`, which refreshes the token, tracks offline and rate limit state, and sends the calls to the mock in mock mode.

- The sign-in helper: [`setup/`](../setup/)

<!-- pages:start -->

## Small folders

- `auth/`: PKCE sign-in: the config and token files and the helper processes.
- `clock/`: The one service file that imports `Isla.Playback`, loaded by URL so a missing module costs only interpolation and lyrics.
- `library/`: What fills the browser's pages: home, lists, search, queue, recent and the drill-in pages.
- `lyrics/`: Lyrics from LRCLIB: lookups, the per track cache, prefetch and the timing offset.
- `place/`: Where Spotify was left, shared by every monitor and kept in a state file.
- `playback/`: The polled player state and the commands that play, control and pick a device.
- `queue/`: Isla's own "Queued by you" list and the Spotify Connect device list.
- `rows/`: Builders of the browser's rows from Web API objects.

## Files

- `CoverTone.qml`: The playing cover's dominant color for the aura: ColorQuantizer on a local copy of the track's small image.
- `MockRunner.qml`: Mock backend queue: answers Spotify API calls from dev/mock-backend.js after a delay, in mock mode.
- `SpotifyApi.qml`: Spotify Web API transport: authorized XMLHttpRequest calls with token refresh, network and rate-limit state, and the mock backend.
- `SpotifyLibrary.qml`: Spotify account and library: the signed-in profile, the browser's pages of rows, and saving to the library.
- `api-transport.js`: Pure helpers of the Spotify Web API transport: URL splitting, error text and the XMLHttpRequest call.
- `format.js`: Display helpers for Spotify API objects: times, image picks, artist lines and the player's track shape.
- `links.js`: Parses Spotify links (spotify: URIs and open.spotify.com URLs) into canonical spotify:<kind>:<id> URIs.

<!-- pages:end -->
