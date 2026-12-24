# YouTube Music restyle

The stylesheet and script partials injected into YouTube Music.

`YouTubeMusic.qml`, one folder up, lists them in order. The scripts share one function scope, and `js/store.js` must come before the partials that read the page's store.

<!-- pages:start -->

## Small folders

- `css/`: The island's look: palette, controls, frame, browsing, player bar, now playing and menus.
- `js/`: Keeps the page to audio, never video, and sets the cover, media artwork and tab names.

<!-- pages:end -->
