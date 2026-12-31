# Services

The singletons that hold shared state and talk to the system.

A service answers one question for the whole shell, such as what plays or which network is up. Views read its properties, call its functions and draw nothing back into it. A service should not import a view, so that any view, IPC handler or other process entry can use it.

Add one when several views or monitors need the same state, or when something has to talk to the system. State that one view uses stays with that view. A service reaches the system in one of these ways:

- a Quickshell integration (PipeWire, Bluetooth, notifications, Hyprland)
- a command line tool, run through a process or `core/CommandQueue.qml`
- a file it watches
- a helper process over JSON lines: `core/IslaSystem.qml` for `isla-system`, `core/CoreProcess.qml` for another helper

Prefer events to polling. Where watching costs something, views hold the watch only while they are on screen (`SamplerWatch`, `TailscaleWatch`, `VpnWatch`).

- How processes and helpers fit: [`docs/architecture.md`](../../docs/architecture.md)
- The system helper's messages: [`packages/isla-system/PROTOCOL.md`](../../packages/isla-system/PROTOCOL.md)

<!-- pages:start -->

## Small folders

- `annotate/`: The Annotate session: whether one runs, its tool, crops and phase, and where the picture goes.
- `attention/`: Which windows ask for attention.
- `audio/`: Which outputs, inputs and app streams PipeWire has, and which apps record a microphone.
- `bluetooth/`: Which devices wait to pair, and whether the adapter scans or is discoverable.
- `calendar/`: What is on the agenda and which meeting is on, as filled by the calendar app.
- `camera/`: Whether the floating camera is open, with what settings, and which cameras are plugged in.
- `capture/`: What a screenshot or recording session is taking, and where it is saved.
- `clipboard/`: What was copied and pinned, and pasting it back.
- `core/`: How the shell runs things: helper processes, queued commands and detached apps.
- `demo/`: Whether demo mode hides private content, and what stands in for it.
- `desktop/`: Which apps are installed, which match a search, and which icon each gets.
- `display/`: How bright each monitor is, how warm the screen is, and what the monitors are called.
- `focus/`: Which sites and apps are blocked now, until when, and how to pause the block.
- `games/`: The game settings (frame rate limit, overlay) and which games run.
- `greeter/`: Who can sign in at the login screen, and how the sign-in goes.
- `guide/`: Which features Isla has, and what opening each one runs.
- `i18n/`: Which language the shell speaks, and how it fills translated text.
- `island/`: What all the monitors' islands share: their decks, Pending, the timer and the scrim.
- `keyboard/`: Which keyboard layouts exist and in what order.
- `launcher/`: What the launcher computes: calculator answers, emoji matches and Super taps.
- `location/`: Which places match a name typed in the Location setting.
- `lock/`: What the lock screen needs: password check, facts from the island, media and power.
- `modal/`: Whether a card is up that other keyboard grabs must yield to.
- `monitors/`: Which resolution, scale and refresh rate each monitor has, and changing them for the session.
- `network/`: Which network devices exist and the details of a connection.
- `nixos/`: How a NixOS switch is going, and starting one.
- `notes/`: What the Scratchpad note says.
- `palette/`: Which system palette and light or dark mode apply, and writing them to other apps.
- `peripherals/`: Which Logitech mice and headsets are found, their battery and settings, and changing them.
- `plugins/`: Which plugins are installed, running or failing, and what they add.
- `polkit/`: Which admin password is being asked for, by whom, and sending the answer.
- `power/`: The power mode, Game mode, Keep awake, idle settings and session actions.
- `privacy/`: Which apps use the microphone, a camera or the screen.
- `profiles/`: Which device profiles are saved, which is on, and which each game gets.
- `recorder/`: Whether the screen is being recorded, and how a recording starts and ends.
- `sampler/`: The machine's live CPU, memory, GPU and temperature numbers.
- `state/`: The open views and saved settings (`IslaState`), and the colors, fonts and glyphs (`Theme`).
- `system/`: The time, what plays, the weather, the status line, the OSDs and app windows.
- `tailscale/`: Whether Tailscale is up, who is on it and which exit node is used.
- `text/`: How to make a name chosen by a device or app safe to show.
- `theme/`: Which themes exist, and the color tokens of the active one.
- `tools/`: The color picked from the screen, or the text read from a region of it.
- `vpn/`: Whether a VPN is connected (NordVPN or Pritunl), and connecting it.
- `wallhaven/`: What a Wallhaven search finds, and downloading a result.
- `wallpaper/`: Which wallpaper each output shows, and whether a moving one plays.
- `workshop/`: Which Wallpaper Engine videos the Steam Workshop offers and which are subscribed.

<!-- pages:end -->
