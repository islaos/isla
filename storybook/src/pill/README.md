# Pill

The pill is the island hanging from the top edge, mocked here as a fidelity reference of the Quickshell pill in `shell/`.

It is not a redesign. `IslaShape.jsx` ports the body and its two shoulders exactly. `Pill.jsx` sizes the body with PillMotion's three springs and draws the pager or the open card inside it. The pager holds Home at rest (`RestForm`, with its media slots) and a notification banner. The open card is Now playing. Every number comes from `pill.spec.json`, and the table below says where each one is in the shell. "Guessed" means the shell does not state it, so the mock picked a value. All motion is in story time, using `useHistory` and `springStep`/`springAt`, so every frame link (`&globals=islaTime:0.3`) shows the same picture.

| Spec key | Value | Source |
|---|---|---|
| shape.shoulder | 9 | shell/ui/IslaShape.qml:17 |
| shape.shoulderOverlap | 1 | shell/ui/IslaShape.qml:70 |
| shoulder path, concave arc centred on (0, size) | | shell/ui/IslaShape.qml:76-101 |
| body: square top, clamped radius on bottom corners | max(0, min(r, h/2, w/2)) | shell/ui/IslaShape.qml:27, 40-43 |
| body color rest to sheet by openness | | shell/ui/IslaShape.qml:25, Theme.qml:142-144 |
| shape.compactHeight | 32 | shell/pill/IslaWindow.qml:68 |
| shape.opennessSpan | 40 | shell/pill/IslaWindow.qml:211 |
| shape centred, body clipped at x = shoulder | | shell/pill/IslaWindow.qml:207, 225-228 |
| shape.openShadow | blur 28, y 8, opacity openness | shell/pill/IslandShadow.qml:22-25 |
| shape.restShadow | blur 16, y 4, opacity 1 - openness | shell/pill/IslandShadow.qml:33-36, derive.js:132 |
| shadow blur mapped 1:1 to CSS box-shadow blur | | guessed |
| springs.growing.width | 0.44 / 0.74 | shell/pill/PillMotion.qml:70-71 |
| springs.growing.height | 0.5 / 0.72 | shell/pill/PillMotion.qml:77-78 |
| springs.*.radius | 0.42 / 0.9 | shell/pill/PillMotion.qml:84-85 |
| springs.shrinking.width | 0.38 / 0.86 | shell/pill/PillMotion.qml:70-71 |
| springs.shrinking.height | 0.4 / 0.88 | shell/pill/PillMotion.qml:77-78 |
| growing unless the pager; follow the pager once settled | | shell/pill/PillMotion.qml:11-12, 27, 37-38 |
| spring epsilon 0.04 | | storybook/src/motion/spring.js:4 (NativeSpring default) |
| springs.frameRate | 120 | guessed (the shell steps on the window's frames) |
| velocity is 0 while following the pager | | guessed (`follow` is native, in Waves) |
| springs.pagerPosition | 0.36 / 0.8, eps 0.0005 | shell/pill/deck/Deck.qml:70 |
| pager.travel | 0.6 of the pager width | shell/pill/glances/GlancePager.qml:146 |
| pager.rubberBand | +min(28, over x 60) | shell/pill/glances/GlancePager.qml:70-72 |
| pager size blends two neighbours | | shell/pill/glances/GlancePager.qml:59-76 |
| pager.page | scale 1 - 0.1 d, blur (d - 0.2) x 7 up to 6, opacity 1 - d | shell/pill/glances/GlancePage.qml:70-79 |
| pager.reveal | delay 120, out 110, from 0.9 | shell/pill/glances/GlancePager.qml:126-128 |
| reveal in 300 OutCubic, out 130 InQuad, scaled by distance; blur (1 - p) x 0.7, blurMax 20 | | shell/ui/Reveal.qml:18-22, 33-37, 62-63 |
| MultiEffect blurMax to CSS px is / 3 | | shell/pill/glances/GlancePage.qml:110-113 |
| card.section | delays 60, 100, 140, from 0.97 | NowPlayingCard.qml:43-66, Section.qml:13-14 |
| states.rest.body | 16 + clock + 16, h 32, r 16 (68 at "09:41") | RestForm.qml:42-43, HomeRow.qml:37-41, GlanceRow.qml:14 |
| rest clock | 14 bold, tnum, ink | shell/glances/home/ClockText.qml:9-13 |
| states.media.layout.slot | 28, width 320 ms, opacity 240 ms OutCubic | shell/glances/home/MediaSlot.qml:14-28 |
| states.media.body | + 28 + 28 (124 at "09:41") | RestForm.qml:71-79, 160-168 |
| media artwork | 20, r round(0.24 x 20) = 5, glyph 0.46 | RestForm.qml:76, Artwork.qml:24, 26-31 |
| media waveform | 4 bars, 3 wide, gap 2, h 14, two sines | shell/ui/Waveform.qml:23-28, 49 |
| states.notification.body | h 56, r 26 (width follows the default strings) | NotificationRow.qml:32-34 |
| notification layout | x 10, gap 12, face 36, text max 300, right 16 | NotificationRow.qml:20-21, 34-41 |
| notification text | 14 bold, app 11 faint 6 apart, body 12 dim, column spacing 1 | NotificationRow.qml:68-110 |
| notification "now" | 12 faint, left pad 4 | NotificationRow.qml:117-121 |
| lifeRing | 18, stroke 2.5, from 12 o'clock, track fillHover | NotificationRow.qml:128-129, LifeRing.qml:73, 99 |
| lifeRing.dwellMs | 5000 | shell/pill/deck/TempState.qml:35 |
| states.open.body | 420 x 240, r34 | NowPlayingCard.qml:10, GlanceCard.qml:20-25 |
| open padding and gap | 14 12 12, 10 | shell/glances/parts/CardBody.qml:10-21 |
| open head | 48, badge 40 in accentTint, glyph 19, text x 56, 16 / 12.5, chevron 28 | CardHead.qml:28-74, 105-119 |
| open mediaBox | 106, r22, art 56 r12 at (12, 10), titles 15 / 13, transport 30 + 40 + 30 gap 4, right 14 | MediaBox.qml:21-31, 63-84, 101-136 |
| open foot | 40, r20, x 16, icons 16, note 13 at right 14 | shell/glances/parts/Foot.qml:21-62 |
| foot icons 8 apart | | guessed (FootIcon is not in the shell tree; the lead row spacing is Foot.qml:40) |
| card sits at y 0 in the body, centred in x | | guessed for y; x from Activity.qml centring |

Not reproduced: hover expand (IslaSettings hover defaults to "none"), the workspace pip, in-use dots and status marks, the far jump crossfade, the swallow kick, reduced motion, the app brand tones of the life ring (the mock keeps the accent so that no color is hardcoded), and real album art or app icons (the fallback glyphs stand in).

<!-- pages:start -->

## Modules

- [`content/`](content/README.md): What sits inside the pill.
- [`motion/`](motion/README.md): Motion for the pill, all pure functions of the story history and the story time.

## Small folders

- `story/`: The component behind the Pill stories.

## Files

- `IslaShape.jsx`: Port of shell/ui/IslaShape.qml: the island body hanging from the top edge, square on top, rounded below, with a concave shoulder on each side.
- `Pill.jsx`: The island at the top of the screen: IslaShape sized by PillMotion's springs, its shadows, and the pager or the open card inside the clipped body.
- `Pill.stories.jsx`: The pill's stories: each resting, playing, notifying and open state, a scripted tour through them, and one driven by clicks.

<!-- pages:end -->
