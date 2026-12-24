# Spotify mock

The fake Spotify and LRCLIB behind the mock backend, with fixtures ported from the design mock.

`../mock-backend.js` is the entry for Spotify calls. It keeps one store (`state/`), answers by endpoint (`routes/`) and builds Web API JSON (`objects/`).

<!-- pages:start -->

## Modules

- [`covers/`](covers/README.md): The PNG covers of the mock catalog, generated from the design mock.

## Small folders

- `objects/`: Builders of the Web API JSON for artists, albums, tracks, shows, playlists and devices.
- `routes/`: The mock endpoints: catalog, entities, library and player.
- `state/`: The mock account and playback store, its named scenarios and the large library.

## Files

- `catalog.js`: Mock Spotify fixtures, ported from the design mock's data.js: artists, albums, the show, playlists, the library, history.
- `lyrics.js`: Mock LRCLIB: the fake catalog's lyrics records, answering /api/get and /api/search offline.
- `player-commands.js`: Mock Spotify player commands: play a context or uris, transfer, and the /me/player/<name> commands on the store.
- `render-covers.js`: Renders the mock's generated covers (assets/js/covers.js) to the PNGs in covers/ (node).
- `responses.js`: Mock Spotify response builders: errors, empty replies, paged lists and the account-wide failures.

<!-- pages:end -->
