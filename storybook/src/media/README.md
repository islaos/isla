# Media

The island's two music players, each drawn as its own family:

- **Spotify**, Isla's native client, ported view for view: glance,
  player, browse, lyrics, and one cover that flies between them.
- **YouTube Music**, rebuilt as a native island window instead of the
  web page Isla embeds today.

Every artist, album, song and lyric is fictional. Every cover is drawn
generatively (`parts/Cover.jsx`), never real album art.

## Stories

| Title | Stories |
|---|---|
| `Apps/Spotify/Glance` | Compact, Compact paused, Row, Open and fold, Interactive, Hub media card |
| `Apps/Spotify/Now Playing` | Playing, Without strip, Paused, Controls, Seeking, No lyrics, Nothing playing, Interactive |
| `Apps/Spotify/Browse` | Home, Search, Search songs, Album, Playlist, Artist, Queue, Track menu, Queued menu, Loading, Empty, No results, Failed, Offline |
| `Apps/Spotify/Lyrics` | Synced, Break, No lyrics, Following, From the strip |
| `Apps/Spotify/Flows` | Play a song, Open album, Queue a song, Interactive |
| `Apps/YouTube Music/Browse` | Home, Home focus, Explore, Library, Library empty, Search recent, Search, Search songs, Search no results, Album, Playlist, Artist, Track menu, Loading, Failed, Offline |
| `Apps/YouTube Music/Now Playing` | Up next, Lyrics, No lyrics, Related, Seeking, Nothing playing, Open from glance |
| `Apps/YouTube Music/Flows` | Play a song, Open album, Queue a song, Interactive |

Story time is song time:

- The playhead, the lyric lines and the equalizer bars are computed
  from the story clock. So are the cover's spring (0.46 / 0.82) and the
  loading sweep.
- The `Interactive` stories take the pointer and the keyboard:
  - right click, or the Menu key, on any row;
  - arrows to seek by 5 s;
  - `Esc` steps back one level.

## Layout

```
media/
  data/        catalog.js (fictional artists, albums, tracks), lyrics.js
  parts/       shared by both apps: ChipTabs, Cover, Equalizer, FadeList,
               LikeButton, Scrubber, Skeleton, TrackRow, Transport (+ mediaGlyphs)
  spotify/     spotify-model (spotifySpec), spotify-act, spotify-menu,
               SpotifyStage, FlyingCover, glance/ player/ browse/ lyrics/ stories/
  ytmusic/     yt-model (ytSpec), yt-act, YtStage, frame/ (Guide, PlayerBar),
               pages/ (Home, Search, Collection, NowPlaying, ...), stories/
```

## Spec

Paths are under `shell/`. A value that has no line cited is proposed.

### Spotify

| Part | Value | Source |
|---|---|---|
| Island | 580 wide | `apps/spotify/SpotifyView.qml:15-19, 41` |
| Player | 200 tall; 238 with the lyric strip; 212 with nothing playing; radius 32 | `apps/spotify/SpotifyView.qml:15-16`, `apps/spotify/player/NowPlaying.qml:10-13` |
| Browse and lyrics | 580 x 458, radius 30 | `apps/spotify/SpotifyView.qml:17-18, 49` |
| Cover | one cover on one spring, 0.46 / 0.82 | `apps/spotify/view/FlyingCover.qml:14` |
| Result row | 48 tall, art 40 at x 8, title 14, subtitle 12.5 | `apps/spotify/browse/results/ResultRow.qml`, `browse/results/row/` |
| Section chips | 28 tall | `apps/spotify/browse/bar/SectionTabs.qml`, `browse/bar/Chip.qml` |
| Page hero | cover 96 | `apps/spotify/browse/DrillHero.qml:1, 59` |
| Seek groove | 4 px, 6 px under the pointer, a 12 px knob | `apps/spotify/player/scrub/Scrubber.qml`, `ScrubberTrack.qml`, `ScrubberKnob.qml` |
| Volume | 32 mute button, an 88 px slider | `apps/spotify/player/VolumeControl.qml` |
| Glance | 224 x 32 on the resting pill; 384 x 56, radius 26, as the page on screen | 32 tall: `glances/media/MediaRow.qml:11, 18`; widths proposed |
| View crossfade | 360 ms, the new view from scale 1.08 | proposed |

### YouTube Music

Everything below is proposed. Today Isla shows the YouTube Music web
page in a zoomable window, 1100 x 700 at 1440p and never narrower than
940 (`apps/ytmusic/YouTubeMusicView.qml:4-14`).

| Part | Value |
|---|---|
| Window | 940 x 600, radius 30, gap 8 (the web window's minimum width) |
| Guide | 200 wide, items 40 tall, radius 12 |
| Search | the kit's 36 px field, 420 wide |
| Content | x 216, y 56, 716 x 456, padding 16 |
| Shelf | heads 20 on a 28 line; cards 148 wide, gap 16, radius 12; title 14, sub 13 |
| Rows | the shared 48 px TrackRow |
| Player bar | y 520, 72 tall, radius 16; cover 48 (radius 8); play 40, skip 36; seek 420 |
| Now playing | cover 300, radius 24, and its glow at 0.38; side panel 300 |
| Lyrics | lines of 26, text 16 |
| Glance | 224 x 32, radius 16 |

## Changes from today's Isla

### Spotify

The port keeps today's sizes, spring and behaviour. Two states change:

- **No lyrics keeps the strip.** Today the strip leaves and the player
  drops to 200 (`player/NowPlaying.qml:31`). Here the strip stays and
  says "No lyrics for this song" in faint ink. The player does not jump
  between songs, and the missing lyrics are stated, not implied.
- **Nothing playing points somewhere.** Today the ResumeRow takes the
  transport's place (`player/NowPlaying.qml:13, 201`). Here a quiet empty
  state offers the two ways in, Search and Liked Songs.

The glance's two widths are proposed, since the shell sizes it from its
content.

### YouTube Music

All of this is new, since today it is the web page:

- **A native window in the island**, sharing Spotify's parts (rows,
  scrubber, transport, chips, skeletons, menus), so the two players read
  as one family.
- **No video.** The island plays music. The cover and its glow take the
  video's place on Now playing.
- **The kit's 36 px search field** instead of the page's 40, to match
  every other field in Isla.
- **48 px rows** instead of the page's 56: denser, and the same as
  Spotify's.
- **Mood chips on Home.** They re-deal the quick picks, and the lit pill
  springs between them.
- **A top result with its own Play** at the head of search results.
- **Recent searches** when the field is empty. Each one can be removed,
  or all of them cleared with Undo.
- **Up next ends in Autoplay**, so it is clear what plays after the
  album.
- **Synced lyrics in the side panel.** Pressing a line seeks to it.
- **Loading, failed and offline states** in Isla's words, each keeping
  the player bar playing.

## Unsettled

- **No cover flight in YouTube Music.** The cover does not fly from the
  bar to Now playing. It crossfades instead.
- **The window size.** 940 x 600 is a proposal. It is the web window's
  minimum width, at a height that fits the island.
- **Hub media card.** It is drawn from `glances/media/MediaBox.qml` for
  context only, unchanged.

## Kit candidates

- `parts/ChipTabs`
- `Cover`
- `Scrubber`
- `Skeleton`
- `TrackRow`
- `FadeList`
- `LikeButton`
- `Transport`
