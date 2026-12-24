# Spotify player

The full player of the Spotify app and the mini player it folds into.

`NowPlaying.qml` is the full player. These files only show state and call `Spotify`; the commands live in [`service/`](../service/README.md). The cover is not drawn here: the view owns it.

<!-- pages:start -->

## Small folders

- `header/`: The titles, the like button and the device chip with its notices.
- `scrub/`: The slider used for the playback position and the volume.
- `states/`: What the player shows with nothing playing or on a Free account.

## Files

- `CoverArt.qml`: Cover art clipped to a rounded square or circle: image, 2x2 mosaic, a tinted tile until it loads, or a skeleton.
- `MiniButtons.qml`: The buttons of the mini player: lyrics, previous, the solid play disc and next.
- `MiniPlayer.qml`: The player folded into a 60 px capsule at the foot of the browse and lyrics presentations.
- `NowPlaying.qml`: Spotify's full player: titles and device chip, the lyric strip, the position and the transport (the cover belongs to the view).
- `PlayerShortcuts.qml`: Player shortcut buttons at the left of the transport: search, queue and lyrics.
- `PositionRow.qml`: Player position row: elapsed time, the seek scrubber with its drag preview, and the time left.
- `Shifted.qml`: A Reveal whose rows below the lyric strip move with it, 300 ms OutCubic (instant under reduced motion).
- `TransportControls.qml`: Player transport: shuffle, previous, the solid play disc, next and repeat (back 15 and forward 30 for episodes).
- `TransportRow.qml`: The shortcut chips on the left, the transport in the middle and the volume on the right (552 x 52).
- `VolumeControl.qml`: Player volume: the mute toggle glyph and an 88 px live scrubber with a percent tooltip; dim when the device has a fixed volume.

<!-- pages:end -->
