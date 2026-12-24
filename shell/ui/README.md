# Shared widgets

Widgets shared by every view.

Put a widget here when more than one module uses it. It may read `Theme` and other services, but imports no view module.

Animate with `Spring`, or with `wave/` for loops and overlays: those step on one window's frames, so they wake no other window.

<!-- pages:start -->

## Small folders

- `circle/`: The face and level ring of `CircleButton`.
- `menu/`: The keys, rows and animation of `ContextMenu`.
- `motion/`: Hover fills, hover areas that ignore content moving under a still pointer, and overlay open and close.
- `press/`: Press scale and keyboard focus ring.
- `scroll/`: Hover scroll bars and fades for long lists.
- `wave/`: Loops, springs and tweens on a window's own clock, with fallbacks.

## Files

- `Artwork.qml`: Rounded square image (album art, app icon) with a glyph standing in until it loads.
- `CircleButton.qml`: Circular toggle button with an optional progress ring.
- `ContextMenu.qml`: A right-click menu drawn inside the island, with one submenu level: the Desk's menus, the web apps' page menu.
- `Glyph.qml`: One Nerd Font glyph sized by its em box.
- `IslaShape.qml`: The island's body: square top, concave shoulders, morphing bottom radius, in the theme's rest or sheet color.
- `MenuPanel.qml`: One column of a ContextMenu, built from plain item objects.
- `Reveal.qml`: Wrapper that blurs and fades content in and out as the island swaps presentations.
- `Spring.qml`: Frame-rate independent damped spring that chases `target`.
- `VolumeWheel.qml`: Wheel handler that steps the default sink's volume in 5% notches.
- `Waveform.qml`: Now-playing equalizer bars that bob while playing and flatten when paused.

<!-- pages:end -->
