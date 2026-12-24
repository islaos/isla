# Spotify dev tools

The Spotify mock backend, the dev IPC, the floating harness and the sign-in tests.

The mock answers in place of the network when `ISLA_SPOTIFY_MOCK=1`, so the app runs with no account. The `spotifydev` IPC target drives it and is loaded only in mock mode.

- Using it: [`docs/sandbox.md`](../../../../docs/sandbox.md)

<!-- pages:start -->

## Modules

- [`mock/`](mock/README.md): The fake Spotify and LRCLIB behind the mock backend, with fixtures ported from the design mock.

## Small folders

- `ipc/`: The `spotifydev` IPC: synthetic keys, mock store changes, the state dump and a per frame trace.
- `tools/`: Scripts that shoot the design mock's scenes in the sandbox and compare them with the mock.

## Files

- `SpotifyHarness.qml`: Dev harness: SpotifyView in a floating window, driven over IPC, with mock or live data. @ pragma UseQApplication
- `auth_fixture.py`: Shared fixture for test_auth*.py: loads the helper and fakes the accounts server.
- `mock-backend.js`: In-memory stand-in for api.spotify.com, used when ISLA_SPOTIFY_MOCK=1.
- `test_auth.py`: Tests for the PKCE challenge and the authorize URL of setup/spotify_auth.py.
- `test_auth_login.py`: Tests for the login round trip of setup/spotify_auth.py.
- `test_auth_refresh.py`: Tests for token refresh and logout of setup/spotify_auth.py.

<!-- pages:end -->
