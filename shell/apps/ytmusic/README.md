# YouTube Music

YouTube Music's website, restyled to look like the island.

`YouTubeMusic.qml` is the singleton, built on the web apps base. The page plays through the engine's own MPRIS player, which Media reads like any other.

Google's account sign-in is blocked in this view, so the saved profile holds only youtube.com's session. Sign in by bringing YouTube's cookies from a browser; do not lift the block.

- The shared base: [`web/`](../web/README.md)

<!-- pages:start -->

## Modules

- [`web/`](web/README.md): The stylesheet and script partials injected into YouTube Music.

## Files

- `YouTubeMusic.qml`: YouTube Music service: music.youtube.com as the island's web app, its links, the song it names and saved state.
- `YouTubeMusicIpc.qml`: The `isla-ytmusic` IPC target: toggles YouTube Music (Super+Y), opens, closes and quits it, and opens its links.
- `YouTubeMusicLinks.qml`: YouTube Music links: the music.youtube.com page for a link, YouTube's sign-in pages, Google's account hosts, and the song in a page title.
- `YouTubeMusicView.qml`: YouTube Music activity: the island grows into a zoomable window hosting the shared YouTube Music page.

<!-- pages:end -->
