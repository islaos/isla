# User-facing terms

Isla's own UI is English: labels, tooltips, placeholders, spoken
(screen reader) text, toasts and the notifications the shell posts. Pages
of the web apps (Slack, WhatsApp, Discord, Telegram, YouTube Music) follow their account's language and are
not translated. Dates and times use Qt's formatting (`Qt.formatTime`,
`Qt.locale().toString`), never hand-written month or weekday names.

Keep one term per concept. Sentence case everywhere ("Pin expanded pill",
not "Pin Expanded Pill"), except the product names.

## Parts of the shell

|Term|Meaning|
|---|---|
|island|the whole shell at the top center, on every monitor|
|pill|the island's shape; "expanded pill" and "minimal pill" are its forms|
|glance|one item of the pill's carousel|
|bubble|a glance popped out beside the pill|
|card|what a glance opens|
|quick actions|the menu of a glance (right click)|
|edit mode|reordering glances and choosing which ones show in the pill|
|panel|what a click on Home, Super+I or a double tap of Super opens: the hub, with the status head, the widgets and the tools|
|rest|the pill when nothing is happening ("Return to rest after")|
|window switcher|the Alt+Tab overlay: the open windows by recency, grouped per workspace; its head reads "Workspace {n}" and "Tab next, Shift+Tab back, Esc cancel. Release Alt to switch."; the windows Super+D minimized come last, in a group labelled "Minimized", and choosing one brings it back to the current workspace|
|workspace overview|the Super+grave overlay: every workspace of every monitor at once, one section per monitor, each workspace a miniature of its windows; its head reads "Workspaces" and "Drag a window onto a workspace to move it."; each monitor's workspace on screen wears the accent ring, so two monitors show two rings; a workspace asking for attention keeps its `inkDim` label and gets the attention dot, as in the window switcher|
|asks for attention|a window that wants the user (Hyprland's urgent): its workspace wears the attention tint in the pill's strip, and the workspace flash reads "{App} asks for attention" (the window's title when it has no app id, else "A window asks for attention"); focusing the window or its workspace clears it|

## Glances

|Name|Was|
|---|---|
|Home|Início|
|Calendar|Calendário|
|Timer|Timer|
|Media|Mídia|
|Lyrics|Letra|
|Weather|Clima|
|Track|Faixa (the track peek)|
|Notification|Notificação|
|Pending|Pendentes|
|Call|Chamada|
|Meeting|Reunião|
|VPN|VPN|
|Tailscale|new: tailscaled's state, exit node and peers (the glance and its card)|
|NixOS|new: the NixOS switch: a static glance whose card starts one (Switch) when the island has a switch command, and a live glance while one runs|
|Screen recorder|new: a recording while it runs (a live glance, no card)|
|Scratchpad|new: the note card, one plain text note|
|Focus|new: the block of distracting sites and apps on a schedule (the glance, its card, the Settings section)|

## Actions and states

|Term|Use|
|---|---|
|Island settings|the Settings app's section for the island itself (glyph `island`); Home's quick action and the launcher's result open the app there. Not a place of its own|
|Search apps, Features, Settings, Power|the panel's tools at the end of the tray row, their tooltips with the keybind ("Super, Super twice: panel", Super+/, Super+Shift+,); Settings opens the app at its last section and its Close goes back to the panel; Features carries the accent dot while something is new|
|Features|every Isla feature with its one line and keys, opened from there: the Features map (Super+/, the panel's tool, the launcher's `?`, "features", "help" or "shortcuts", `isla-guide`), a card over the dimmed desktop with every feature in four columns of areas (Apps, Launcher, Session, Screen, Desktop, System, Island), and the Settings app's Features section (glyph `compassOutline`), the same list by area. Both read one registry (`shell/services/guide/features.js`)|
|Type to search, Search features, {n} features, {n} of {m} features match, Nothing matches "{q}"., Nothing to open, Try other words.|the Features map's and section's field and head lines|
|New, New since you last looked, {n} new since your last look|a feature that landed after the last look at Features (state.json's `guideSeen`): the accent dot on the map and on the panel's tool and the Settings sidebar, the New mark and the first group in the Settings section|
|Enter opens, Esc closes; Shows by itself, Beside an open app, Opens a file, Their own keys|the map's foot, and the words a row shows in place of keys: a feature no list opens (Administrator prompts, Keep open, Isla Viewer, which opens on a picture or a video) or one with keys of its own (Volume and media keys)|
|Edit glances|enter edit mode; "Done" leaves it|
|Show in pill / Home only|edit mode's eye: a glance in the carousel, or only on the panel (the default; live and temporary glances always show)|
|Pin expanded pill|the expanded pill as the rest form: Home's quick action and a switch in Island settings; no keybind|
|Keep open / Stop keeping open|the button beside an open app: kept open, a click outside leaves the app on screen|
|Pop out as bubble / Return to island|bubble quick actions|
|Do not disturb|the switch; "Turn on Do not disturb" as a button|
|Demo mode, Hide music too|Super+Alt+P and Island settings; its OSD says "Demo mode On" or "Off"; a hidden real notification reads "{app}", "New message"|
|Notifications|the notifications screen and the notification size|
|Reply, Send reply, Sending, Sent, Not sent, Try again|reply field|
|Mark as read, Mark all as read|notifications and Pending|
|Mute {app} for 1 h|notification quick action|
|Close, Back, Back to panel, Back to Control center|card and screen heads; a view opened from the panel or the Control center goes back there, every head reading the same words (DeckPanel's backLabel)|
|Pending, Earlier, All read|notifications screen sections|
|Play, Pause, Previous, Next, Like, Liked, Repeat, Shuffle|media|
|Now playing, Up next|media card|
|Playing now|the media card's list when more than one thing plays|
|Open player|the media glance's quick action for its card, since a click goes to where it plays; "Go to {title}" is the card's cover and titles to a screen reader|
|Start, Pause, Resume, Reset, Stop, +1 min|timer and stopwatch|
|Stopwatch, Alarm, Weekdays|timer card tabs and alarm days|
|Answer, Decline, Message, Leave, Leave call|calls|
|Mute microphone, Unmute microphone, Camera, Share screen, Sharing|calls|
|Turn on, Turn off, Cancel, Connecting, Turning off|VPN power, its card and quick actions|
|Fastest server, Search countries, Choose a country, No country matches|VPN country picker|
|Log in, Connected for 12 min, Turn on connects to {country}|VPN card|
|Tailscale, exit node off, via {node}, {n} peers, Off, Needs login, Needs approval, Not running, Starting, Turning on, Turning off|the Tailscale glance's line, its bubble and its card's switch|
|Exit node, None, Traffic goes out from this device, Use {node}, Turn off exit node, Peers, {n} of {m} online, Offline, Peers and exit node|the Tailscale card and quick actions|
|Needs operator: run sudo tailscale set --operator=$USER|the Tailscale card when tailscaled lets only root and its operator change it|
|Connected, In use by another user, Changing exit node|the Tailscale card's head line without a tailnet name, a state line, the loading bar's name|
|Log in with tailscale login in a terminal.; An admin of the tailnet has to approve this device.; Another user of this computer runs Tailscale.; tailscaled is not running.|the Tailscale card's line when the switch cannot turn it on|
|No other devices in this tailnet yet.|the Tailscale card's empty peers|
|Tailscale is not running.; Tailscale refused: {reason}; Tailscale did not answer. Try again.|the Tailscale card's error line after a change fails|
|Switching, Switched, Switched, some services failed, switching (the phase line when the island came back mid-run and the phase is unknown), Switch failed, evaluating, downloading {n} of {m}, building {n} of {m}, activating, Dismiss|the NixOS glance and card; "Switching" also names its loading bar|
|The new generation is active.; The new generation is active. systemctl --failed lists what did not start.; The switch failed. Its log is in the terminal that ran it.|the NixOS card's line once the switch ended, when nix gave no error of its own|
|Switch, Show log, Hide log, Copy log, Copied, Cancel, Cancel switch, Try again, Follow the end|the NixOS card's buttons (Switch at rest, the log buttons and Cancel while the island's switch builds, Try again after a failure) and Cancel switch in its quick actions; Follow the end is the log's arrow back to its last line|
|Builds this computer's configuration and switches to it. It asks for your password before anything changes.|the NixOS card's line at rest, beside Switch; the password dialog is the confirm step|
|Waiting for your password, waiting for your password|the NixOS card's subtitle and phase while polkit's dialog asks for the switch's activation|
|Switched at {time}, Switched with failed services at {time}, Switch failed at {time}, Switch cancelled at {time}, Cancelled at {time}, nothing changed (the password dialog dismissed), No switch from here yet|the NixOS card's subtitle at rest and Home's tile: the last switch the island ran or saw ("on {date} at {time}" before today)|
|The build is done. Cancel in the password dialog to stop without changes.; Activating cannot be cancelled. The island restarts during it and comes back here.|the NixOS card's line once Cancel is gone|
|The new generation is active, but these did not start: {units}.; The switch failed. Show log has the details.; The switch could not start.; Not authorized, or pkexec is not available. Nothing was switched.; The activation refused the new system. Nothing was switched.|the NixOS card's lines for the island's own switch|
|Join, Snooze 1 min, Decline, Dismiss|meeting; Dismiss takes it off the island and sends no reply, Decline answers No|
|Add to sidebar / Remove from sidebar|Isla Files: a folder's menu adds it to the sidebar's Folders (the GTK bookmarks, shared with other file managers); a bookmark's right-click menu removes it|
|Larger previews, Smaller previews; Zoom|Isla Files' list, in a folder with pictures, videos or PDFs: the View options rows and the status line's hint that size the rows' previews (Ctrl+= / Ctrl+- / Ctrl+0, Ctrl+wheel); the size is kept|
|Lyrics are unavailable|Spotify's lyrics view when Isla.Playback did not load: "Isla's playback module didn't load."|
|Home, Playlists, Albums, Artists, Liked, Recent, Queue|Spotify's library tabs; their lists are headed "Your playlists", "Your albums", "Artists you follow"|
|Recently added, Your order, A to Z|a Spotify list's sort control (Liked Songs and Your albums: Recently added or A to Z; Your playlists: Your order or A to Z; Artists you follow: A to Z only); "Sorting, 1,250 of 5,000" while A to Z loads the whole list|
|scroll bar, fast-scroll bar, index bubble|every scrolling pane's bar on its right edge, hidden until the pointer is on that edge (EdgeScroll in the island, `/apps/web/js/scrollbars.js` in the web apps); on Spotify's long lists it is the fast-scroll bar, with the bubble beside it while dragging: the letter (A to Z, digits and symbols under "#"), the month added ("Mar 2024"), or the position ("1,240")|

## Focus

|Term|Use|
|---|---|
|Focus until {time}|the card's title while the block is up; "until {time}" after "Focus" in the pill|
|Unlock, Unlock for 15 minutes|starts the 60 s wait that pauses the block; never "disable" or "turn off"|
|Unlocking in {m:ss}|the card's title during the wait|
|Keep focusing|cancels the wait|
|Paused, {m:ss} left; Blocked again at {time}|the card during a pause|
|Block now|ends a pause|
|Focus is off; Starts {day} at {time}|outside the schedule|
|Time off, Take time off, End time off; Time off through {day}|the Settings page's holiday switch: no block at all through a last day picked, back on its own the day after (config.json's `offUntil`)|
|{App} is blocked|the temporary glance when a blocked app's window was closed|
|Window class|how an app is matched (Hyprland's class)|

## Control center

|Term|Use|
|---|---|
|Control center|the screen with the quick toggles and the system pages (Super+C); its head says "Super+C"|
|Wi-Fi, Bluetooth, Do not disturb, Night light, VPN, Dark mode|the tiles; their state lines are "On", "Off", the network's name, "2 connected", the VPN's country, "Connecting", "Turning off"|
|Sound, Output, Input, Apps|the Sound page and its groups|
|Mute, Unmute, Muted|a volume row's button and value|
|Sound plays on {device}|the toast after choosing an output|
|Apps that play sound show here.|Apps with no app playing|
|Plays on {device}, move to the next output|an app's routing chip, for screen readers|
|Microphone muted|the microphone OSD while muted, with the device's name|
|No output, No input, No microphone, Virtual device|missing devices, and a null device's line|
|In use, {app} is using the microphone, {app} is using the camera, {app} is sharing your screen, Since {time}, Mute, Unmute, Microphone muted for every app|the Control center's "In use" group: an app recording a microphone, using a camera or sharing the screen; Mute mutes the microphone for every app, its toast says so; a camera or a screen share has no button; "An app" names one whose name is empty once cleaned, "Isla" a camera or share of its own web apps it cannot name|
|Network, Wired, Wi-Fi, Known networks, Other networks|the Network page and its groups|
|Connected, {speed}, {device}; Cable unplugged; Not connected; Connecting|the wired row's line ("Connected, 1 Gb/s, enp6s0")|
|Connected to {network}, On, not connected, Off|the Wi-Fi row's line|
|Saved, WPA2; WPA3; Open network; Connected; Connecting|a network row's line|
|Wi-Fi is off. The wired connection keeps you online.|the Wi-Fi group while the radio is off (without a cable: "Wi-Fi is off. Turn it on to see networks.")|
|Signal, Security, IP address, Gateway, DNS, Speed|the connected network's details|
|Forget network, Disconnect, Forgot {network}|the connected network's buttons, and the toast after Forget network|
|Password, Show password, Hide password, Cancel, Connect, Connected to {network}|the password form, and the toast once a network connects|
|Wi-Fi passwords have at least 8 characters.; Wi-Fi passwords have at most 63 characters, or 64 hex digits.; That password did not work for {network}.; {network} is out of range.; Could not connect to {network}.; Set up {network} in More settings first.|the Network page's errors: a wrong key only for the key-related failures, any other failure "Could not connect", the last for enterprise and WEP networks|
|VPN, NordVPN, off; NordVPN, connected to {country}; Open VPN|the Network page's VPN row, into the VPN card|
|More settings|the last row of a Control center page: on the Network page "Hidden networks, static IP, proxies" (nm-connection-editor); on Sound "Card profiles, sample rate", on Bluetooth "Adapter name, trusted devices" and on Display "Resolution, scale, refresh rate, arrangement", each opening the Settings app at that section. The app has no More settings rows|
|Bluetooth, My devices, Other devices, Scan, Scanning|the Bluetooth page and its groups|
|Visible as "{name}" while this page is open; Off; No adapter|the Bluetooth row's line: the adapter is discoverable only while the page is open|
|Connected, Connecting, Disconnecting, Paired, Not paired, Pairing, Pair|a device row's line, and the word ending an Other devices row|
|Forget device, Disconnect, Connect, Forgot {device}|an open device row's buttons, and the toast after Forget device|
|Paired with {device}; Could not pair with {device}|the toasts after a pairing the page started (a decline says nothing)|
|Battery {n}%|a device's battery, for screen readers|
|Turn on Bluetooth to use {devices}.; Turn on Bluetooth to use your devices.; No Bluetooth adapter was found.; Devices you pair show here.; Scan to find devices in pairing mode.|the Bluetooth page's empty lines: off (naming the paired devices), no adapter, no paired device, not scanning|
|{device} and {device}; {device}, {device} and {n} more|a list of device names in a sentence: at most two names|
|A Bluetooth device|a device whose name is empty once made safe to show|
|Pair with {device}?, Accept, Pair, Decline, Declines by itself in {n} s.|the pairing card (a live countdown, with a 2 px line draining under it); Pair (beside a code to compare) or Accept pairs, Decline, Esc, a click outside and the timeout refuse|
|Click the card to answer with the keyboard.|the pairing card's foot when a device started the request: the card takes the keyboard only once clicked|
|Check that it shows the same code. If you did not start this, decline.|the pairing card comparing a code|
|It asks to pair without a code.; Allow {device} to connect?; It asks to use {service}.|the pairing card for a pairing with no code, and for a device that is not trusted asking for a profile (audio, calls, media controls, keyboard and mouse input, file transfer, your contacts, your messages, network sharing, a Bluetooth service)|
|Type the PIN {device} shows.; Type the 6 digit code {device} shows.; PIN; 6 digits; Pairing code|the pairing card asking for a PIN or a passkey, and its field (placeholder, spoken label)|
|Pair with {device}, Type this code on {device}, then press Enter on it., Type this PIN on {device}, then press Enter on it., Cancel, Cancels by itself in {n} s.|the pairing card showing a code to type on the device|
|Power, Power mode, Power saver, Balanced, Performance|the Power page and the Power mode tile; the tile is on while not Balanced|
|Lower clocks and quieter fans.; The default for daily work.; Full clocks for games and builds. The GPU stays awake.; Held at {mode} by {app}.; Held at {mode} by {app} while {game} runs.|the line under the mode buttons; Isla's own hold reads "Game mode"|
|Keep awake, For, 30 min, 1 h, 2 h, Until I turn it off|the idle inhibitor (not Caffeine) and its durations|
|No lock and no monitors off for {n} more minutes; ... for {h} h {m} min more; ... until you turn it off; Off: the screen locks after {n} min idle; Off; For {n} min, Until off|Keep awake's line on the Power page (just "Off" while another locker locks or Lock after is Never), and the tile's state|
|Game mode, {game} running|the tile: Do not disturb, the minimal pill, no animations or blur, Performance|
|Session, Lock, Suspend, Log out, Restart, Shut down|the Power page's session buttons|
|Games; Running now, Frame rate limit, Frame pacing, Exceptions, Overlay|the Settings app's Games section (MangoHud in every game launched from Steam, its files written by isla-system) and its groups|
|Off, 30, 60, 90, 120, 144, Custom; No limit; Smooth, Low latency; {n} fps; A whole number from 1 to 1000|the frame rate limit choices (an exception's 0 reads "No limit"), Custom's field and its error; Smooth is MangoHud's early limiter, Low latency its late one|
|exception; Add game, Close Add game, Search your Steam games; Add exception, Edit exception; Remove; Already an exception; {n} programs, pick one; through Proton, native|a game with its own frame rate limit (by its program, the exe Proton runs or a native one), added from the Steam library with Add game, or from Running now|
|{limit}, from the frame rate limit; {limit}, from its exception; Overlay active; Restart the game to apply|a running game's line: what limit it gets and from where, and whether MangoHud is loaded in it|
|Show overlay, Shows: FPS, Compact, Detailed; Position: Top left, Top right, Bottom left, Bottom right|the in-game overlay; Detailed shows every core, the GPU's clocks and power, memory and a frame time graph; hidden, the limit still applies; Right Shift+F12 hides it in game, Left Shift+F1 turns the limit off and on|
|{Action} in {n} s, {Action} now, Cancel; Your apps close and the computer starts again.; Your apps close and the computer turns off.; Your apps close and Hyprland exits.; {App} has unsaved changes in {file}; Could not {action}: {reason}|the session countdown card|
|Lock screen; Password, Unlocking; Caps Lock is off, Caps Lock is on; That password did not work. Try again.; Could not check the password. Try again.; {n} notifications hidden (1 notification hidden); Unlock, Previous, Play, Pause, Next, Suspend, Restart, Shut down|the lock screen (isla-lock): its field and the line under it, the footer; Restart and Shut down ask with the countdown's words|
|Lock after, Turn off monitors after, Lock before sleep, Apps can keep the screen awake|the idle settings (idle.json) isla-idle follows, set in the Settings app's Lock and idle: 5 min, 10 min, 30 min, Never; 1 min, 5 min, Never; With no input; With no input, locked or not; Suspend always locks first, The computer wakes up unlocked; Videos, calls and games that ask for it, Players and browsers no longer hold it; Keep awake and systemd inhibitors still do|
|Lock screen, Preview the lock screen|Lock and idle's second group: "A fixed design: the clock, weather, media controls and the count of hidden notifications. Their content never shows while locked."; Preview locks for real|
|Display, Brightness, Night light, Warmth, Schedule, Manual, Sunset to sunrise, Custom, From, To|the Display page and its groups; its head says "Night light on" or "{n} monitors"|
|Brightness, per monitor over DDC/CI; Main monitor, Second monitor; This monitor does not answer DDC/CI; Brightness needs ddcutil, which did not answer.|the brightness group: a monitor's name and line ("DP-2, 2560x1440, 155 Hz"), a monitor without DDC/CI, no ddcutil|
|Picture, Gaming, Screen; Brightness, Contrast; Color preset, Red, Green, Blue, Gamma, Low blue light; Game mode, Overdrive, Shadow control, Game color, Crosshair, Frame counter; All monitors|the Settings app's Displays: the picked monitor's tabs and its own controls, each shown only when the monitor answers it; night light and the rest sit under All monitors|
|Both monitors|the Control center's brightness row, into the Display page|
|On until {time}, On, Turns on at sunset, {time}; Turns on at {time}; Off|night light's line on the Display page|
|Until {time}, At sunset, At {time}, On, Off|the Night light tile's state|
|Stays as you set it until you turn it off.; Sunset {time}, sunrise {time} in {place}, eased over 30 min.; Sunset to sunrise needs your location, which is not known yet.; The sun does not set or rise here today.; Change location|the schedule's hint (the third one in a polar day or night); its link opens the Settings app's Location|
|Another night light is running. Turn it off, then turn this one on again.; Night light needs hyprsunset, which is not installed.; Night light stopped: hyprsunset quit. Turn it off and on to try again.|night light's errors: a hyprsunset Isla did not start holds the screen's colour, none is installed, it quit by itself|
|Finding monitors|the brightness group's loading bar, for screen readers, while the first detect runs|
|Wallpaper and theme, Turn off monitors, Any key or the mouse wakes them|the Display page's last group|

## System

|Term|Use|
|---|---|
|System|the glance, its Home widget and its card (Super+M)|
|CPU, GPU, Memory, Disks, Network, Top processes|the card's tiles and groups|
|Open btop|the card's head button and the glance's quick action: btop in the default terminal|
|Up {n} days, {h} h; Up {h} h, {m} min; Up {m} min; load {n}|the card's line under "System"|
|{n}° smoothed|the CPU temperature, averaged over the cores and smoothed|
|of {total}, swap {used}; {used} of {total}|memory and disk captions, sizes in binary units read as GB and TB|
|{interface}, bridges hidden|the network group's line when virtual links (bridges, veth, tun) are left out|
|Mb/s, Gb/s, kb/s|network rates, in bits|
|Loading|the loading bar's name for screen readers, where a graph, a value or the process list will appear|

## Launcher

|Term|Use|
|---|---|
|Search apps and settings, = to calculate, : emoji, > clipboard|the launcher field's placeholder; the chips on its right are the three prefixes|
|Calculator, Emoji, Clipboard|the launcher's modes, opened by typing `=`, `:` or `>` first (or a chip)|
|Super tap, double tap of Super|a tap of Super alone opens or closes the launcher; a second tap within 300 ms, with nothing typed, turns it into the panel|
|clipboard history (Super+V)|the launcher opened straight in clipboard mode, with no `>` typed; Super+V again closes it|
|Search the clipboard, Backspace for apps|the field's placeholder in clipboard mode opened by Super+V; Backspace on the empty field (or a chip) goes back to the field's own modes|
|paste, copy|a clipboard item picked with Enter or a click is pasted into the window that had the keyboard when the launcher opened (copied, the launcher closes, the paste follows); opened from one of Isla's own views (an app, the panel) it is only copied; Shift+Enter only copies it|
|Isla|a system result's tag: a feature of Features' registry (a Control center page, a screen tool, a glance's card, a session action, Features itself), or a quick toggle with its switch|
|Lock, Locks the screen; Restart, Shut down, Asks first, 10 s countdown|the session actions among the system results: Lock locks at once, the others open the Power page's countdown card|
|Nothing matches "{q}". Start with = to calculate, : for emoji or > for the clipboard.|no app or system result|
|{expression} = {result}; Enter copies the result|the calculator's block|
|Type a sum or a conversion, like 42 km in mi.; Nothing to calculate in "{q}".|the calculator's empty and failed states|
|Enter pastes, Shift+Enter copies only; No emoji match "{q}".|emoji mode's footer and empty state|
|Clear history, Pin, Unpin, Delete|clipboard mode's actions; pinned items stay through Clear history|
|Pinned, 2 min ago; Image, 1280 x 720 PNG|a clipboard row's line and an image's title|
|Enter paste, Shift+Enter copy, Delete remove; 200 items. Copies that apps mark as passwords are skipped.|clipboard mode's footer: the keys beside Clear history, the sentence on a line under them; only copies with the password hint (x-kde-passwordManagerHint) are skipped, never claimed for every password manager|
|Copy something and it shows here.; Nothing copied matches "{q}".|clipboard mode's empty states|
|Annotate the screen; Draw over the frozen screen, then copy (Super+Shift+D)|the launcher's result that opens Annotate|

## Annotate

|Term|Use|
|---|---|
|Annotate the screen|the toolbar the pill becomes (Super+Shift+D), its name for screen readers|
|Pen, Highlighter, Arrow, Box, Text, Pixelate, Eraser|the tools; the Eraser takes whole strokes and pixelated areas; Pixelate turns a dragged box into 16 px blocks (never a blur), and choosing it freezes the screen|
|Coral, Blue, Green, White|the ink colors' names for screen readers|
|Freeze the screen|the snowflake: the screen copied once and drawn under the strokes, inside a 3 px accent frame; off, the strokes go over the live screen. It stays on while a pixelated area or a crop needs the copy|
|Crop; Free, 16:9, 4:3, 1:1; {w} × {h}; Cancel, Apply|Crop's button on the toolbar and the bar it opens: the ratio, the size in the PNG's pixels, Cancel and Apply (Enter and Esc too); eight handles, thirds while one is held; Undo takes a crop back once the strokes after it are gone|
|Undo, Copy, Copied, Done|Undo takes the last stroke (or crop) away; Copy copies the image and says Copied for a moment; Done copies it, saves it to the screenshots folder (over the shot, from the notification's Edit) and closes|
|Edit|the screenshot notification's button: the shot opens under Annotate's toolbar, and Done saves it over that shot (Copy still copies only)|
|Annotated screenshot; Copied, and saved to {folder}|Done's notification, with Open, Edit and Folder like a screenshot's|
|The screenshot was not saved|the notification when the image could not be written, with the reason ("the file changed since it was saved" when Done would replace a shot that is no longer the file Annotate saved)|
|Annotate is unavailable|the island's note for a moment when Isla.Ink did not load|

## Capture

|Term|Use|
|---|---|
|Capture|the bar the island becomes over the frozen screen (Print, Super+Shift+S), its name for screen readers, the panel's tool (tooltip "Print") and the launcher's result, line "Screenshot, record, or a screen tool (Print)"|
|Screenshot, Record|the bar's two modes|
|Area (Super+Shift+S), Window (Alt+Print), Monitor (Shift+Print)|a screenshot's targets, their keys in the accessible names; Area takes a drag, or a click for the whole screen, Window a click on one, Monitor shoots at once|
|Region (Super+Shift+R), Monitor (Super+Alt+R)|a recording's targets; a region stays with handles and its size until Record (or Enter)|
|Annotate the screen, Pick a color, Text from a region|the bar's tools, with their keys|
|No sound, Microphone, System audio, System audio and mic|the audio button; its pick list says "System audio and microphone", with the footer "System audio is what the speakers play." and "The record keys use this too."|
|Record; Stop recording|the bar's primary button, and the same button while a recording runs|
|Options; Delay: Off, 3 seconds, 10 seconds; Show the pointer; Save to {folder}; Last: {file}|the Options pick list: the wait before the shot (or recording), the pointer in it (screenshots and recordings each keep their own), the folder (Pictures/Screenshots, Pictures, Desktop, Downloads; Videos/Isla, Videos, Desktop, Downloads), and the last capture (a shot or a recording opens in Isla Viewer)|
|Screenshot in {n}; Recording in {n}; Text in {n}; Cancel|the countdown in the pill while the screen is live|
|Screenshot captured; Copied, and saved to {folder}; Open, Edit, Folder|a shot's notification; Open (and a click on it) shows the shot in Isla Viewer|
|Close|the bar's last button (Esc steps back first: a pick list, then a recording's region)|
|Drag a region or click for the whole screen; Click a window; Esc|the hint under the bar while it waits for a selection, gone once a drag starts|

## Floating camera

|Term|Use|
|---|---|
|Floating camera|the camera in a window of its own over every window (Super+Alt+C); never "webcam", "PiP" or "bubble" (a bubble is a glance)|
|Camera|the Settings app's section for it: which camera, shape, size, border and picture|
|Circle, Square, 4:3, 16:9, Tall|its shapes|

## Isla Viewer

|Term|Use|
|---|---|
|Isla Viewer|the island grown into a viewer of pictures and videos (the screenshot notification's Open, "Recording saved"'s Open, Capture's Last, Isla Files and any app through `isla-open viewer`); the player decodes everything in its sandbox, nothing in the island. When the viewer cannot open a file (no player, a locked session), those three Opens fall back to what they did before it: the notification's to the default app, the recording's to Isla Files, a shot in Capture's Last to Annotate|
|{n} of {total} in {folder}|the head's line under the file's name: its place among the folder's pictures and videos, in Isla Files' order ("379 of 381 in Pictures/Screenshots"); the folder under the home is named from it, the home itself "Home"|
|Zoom out, Zoom in; Fit, 100%; {zoom}%|the head's zoom for pictures: the steps (- and +), the readout (read out as "Zoom {zoom}%"), and the pair (0 and 1), each lit while true|
|Copy, Edit in Annotate, Show in Isla Files, Move to Trash, Info, Close|the head's actions, their keys in the tooltips (Ctrl+C, E, F, Delete, I, Esc); Copy copies a picture as a PNG the player decoded again at its full size (never the file's own bytes), a video as the file; Edit is gone for a video and waits for the picture to show, then hands Annotate the same full-size PNG, its transparency kept; its Done saves a new screenshot, or over the file when it is a screenshot Isla saved this session and still the same file|
|Previous, Next|the round buttons on the well's sides (Left and Right)|
|Moved to Trash; Undo|the toast after Move to Trash (no question asked), with Undo (Ctrl+Z) for 8 s, which shows the file where it came back (beside its old name when that was taken); Copied after Copy; "The file was not moved to Trash" (or Isla Files' own error) when the trash job fails, the file never having left the folder; the toast and the file leaving the folder wait for the job to succeed|
|This picture is too large to copy (over 64 megapixels or 16384 pixels a side), This picture is too large to edit (...); This picture can't be copied, This picture can't be edited, alone or with " until it shows" (Copy while the picture loads), ": Isla has no runtime folder (XDG_RUNTIME_DIR)", ": the file is gone", ": it is not a picture Isla knows", ": Isla can't open this format", ": Isla Viewer needs Landlock", ": the file is damaged or incomplete", ": the player stopped while reading it", ": the player took too long to answer", ": the player isn't installed", ": Isla could not write its copy"|the toast when Copy or Edit could not have the player decode the picture again, or the player already refused it (the well's reason: a picture over the caps gets the too large words): nothing is copied and Annotate does not open; a picture is never shrunk to fit|
|Scroll to zoom, drag to move, 0 to fit|the hint at the well's foot the first time a picture is zoomed in a session, for 3 s|
|Play, Pause; Mute, Unmute; Loop; Speed: 0.5x, 1x, 1.5x, 2x; Seek, Volume|a video's transport: Space or K, M, R, [ and ]; J and L (or Shift with the arrows) seek 5 s, Up and Down are the volume; Seek and Volume name its two bars for screen readers|
|Info; Close Info; Name, Type, Size, Dimensions, Format, Duration, Video, Sound, Modified, Folder; PNG image, JPEG image, WebP image, GIF image, AVIF image, MP4 video, WebM video, MKV video, MOV video; {codec}, animated; {codec}, {w} × {h}, {fps} fps; Plays through Isla, None; Copy path|the Info group beside the well (I) and its facts, from the folder's listing and the player; Close Info (I) at its head; Show in Isla Files and Copy path at its foot|
|Keyboard shortcuts; All files, Pictures, Videos|the keyboard help (?) and its groups; its rows, each with its keys: "Previous, next file", "First, last file", "Copy", "Show in Isla Files", "Move to Trash", "Undo Move to Trash", "Info", "Pin the folder strip", "Close"; for pictures "Zoom in, out", "Fit, 100%", "Previous, next file while zoomed", "Move around while zoomed", "Edit in Annotate"; for videos "Play or pause", "Back, forward 5 s", "Volume", "Mute", "Loop", "Slower, faster"; the keys as written on them (Left, Right, Home, End, Page Up, Page Down, Arrows, Up, Down, Space, Delete, Esc, Ctrl+C, Ctrl+Z)|
|Isla Viewer's module didn't load.; Isla.Viewer is missing from the shell's QML import path|the well when Isla.Viewer did not load: the viewer decodes nothing without it|
|This file is gone; Isla can't open this file; This picture is too large ({limit}), This video is too large ({limit}); Isla can't open this format; This file is damaged or incomplete; Isla Viewer needs Landlock; This picture can't be shown, This video can't be shown|the well's error for each player error (`missing`, `not-image` or `not-video`, `too-large`, `unsupported`, `damaged`, `kernel`, then `gpu`, `crashed` and `timeout`), each with its line: "It was moved or deleted after the folder was read", "It is not a picture or a video Isla knows", "Isla opens pictures up to 16384 pixels a side and 64 megapixels" or "Isla plays videos up to 7680x4320, 240 fps and 6 hours", "Pictures: PNG, JPEG, WebP, GIF, AVIF. Videos: H.264, HEVC, VP8, VP9, AV1", "The player could not read it to the end", "The system's Landlock is off or older than Linux 6.2", "The graphics card did not take its frames", "The player stopped while reading it", "The player took too long to answer"|
|Isla Viewer's player isn't installed; Its player or bubblewrap is missing from the system|the well for the player error `unavailable`; `isla-open viewer` sends files to Chrome instead while it lasts (the IPC answers "unavailable")|

## Appearance and palette

|Term|Use|
|---|---|
|Appearance|the Settings app's section (`isla-theme open`, the Wallpaper page's settings button) and its first row: Automatic, Light, Dark; "Super+Shift+T switches; GTK and apps follow" while Isla writes the palette, "The island's own mode" while its writer is off|
|Colors from|where the palette comes from: Wallpaper, Built-in, Custom; lines "Generated from the wallpaper with matugen", "Isla, {palette}", "Your file, ~/.config/isla/palette.json"; "colors.json, as it is" while the palette writer is off, with "Isla's palette writer is off (modules.isla.palette.enable): nothing writes colors.json, so the island reads it as it is." under it|
|Scheme|matugen's scheme for the wallpaper: Tonal spot, Vibrant, Monochrome|
|Palette|the built-in palette chosen (Laguna, ADW); also the built-in theme on the palette's own roles|
|Recolor apps with the palette|the group of switches: Hyprland borders, Isla, GTK and libadwaita, Ghostty, Qt, btop, kitty, Helix|
|Wallpaper and theme, Previous, Next, Random, Browse Wallhaven, Both monitors (All monitors past two), {folder}, {n} images|the Wallpaper page (Super+Shift+W, `isla-wallpaper open`); Browse Wallhaven opens the Wallhaven page whoever draws the wallpaper. The Display page's row line: {wallpaper}, "{wallpaper}, accent from the wallpaper", or "Isla's wallpaper is off"|
|Put images in {folder} to choose them here.; Isla's wallpaper is off, so a pick changes nothing. Turn it on with modules.isla.wallpaper.enable.|the Wallpaper page's empty and off states; its line while off: "Isla's wallpaper is off"|
|Images, Shaders; Shader; {n} shaders, drawn on the GPU; Tide, Isobar, Gale, Relief, Papercut, Agate, Halftone, Reeded, Range, Dune, Swell, Dusk, Orbit, Drift, Aurora, Mesh|the Wallpaper page's source switch (Shaders only with Isla.Wallpaper loaded), the badge on a shader's tile, the label over the shaders and their names in the picker's order; a shader is a moving wallpaper Isla draws itself, nothing downloaded|
|Playing, {fps} fps on {output}; Pause, Play; Frame rate: 24, 30, 60, Display, "The higher, the more power it uses"; Speed: 1x, 2x, 4x, 8x, "How fast the shaders move"; Pause behind windows, "Windows filling the monitor, maximized or fullscreen"; A still wallpaper, "Pick a shader to set it"|the Playback group under the shaders; Pause and Play hold a shader by hand until the next start; Frame rate and Speed are one setting each for every shader, Display every refresh of the monitor, Speed times the shader's own pace (the picker's tiles too)|
|Paused: a game is running; Paused: the screen is locked; Paused: the monitor is off; Paused: Power saver is on; Paused: Reduced motion is on; Paused; Paused: a fullscreen window; Paused: a maximized window; Paused: windows cover the screen|why a shader is paused (WallpaperActivity's reasons), each with when it plays again: "Plays again when it closes", "Plays again after unlocking", "Plays again when the monitor wakes", "Plays again in Balanced or Performance", "Island settings, Reduced motion", "Play to start it again", "Plays again when it leaves fullscreen", "Plays again when it is restored", "Plays again when the desktop shows"|
|Videos; Video; {n} videos (1 video); Put videos (mp4, webm, mkv) in {folder} to choose them here.; Checking; A still wallpaper, "Pick a video to set it"|the Wallpaper page's Videos source (with Isla.Wallpaper and isla-wallpaper-player), the badge on a video's tile, the label over the videos, the empty folder, a tile whose video is being checked, the Playback group with no video set; a video is a file from the wallpaper folder that Isla plays in a sandbox, never in the island|
|Not found, "The file is gone"; Not a video, "No video track Isla can read"; Codec not supported, "Isla plays H.264, HEVC, VP8, VP9 and AV1"; Can't be played, "The file is damaged or incomplete", "The player stopped while reading it"; Can't be shown, "The graphics card did not take its frames"; Too large to play: Over 1 GB, Over 7680x4320, Over 240 fps, Over 6 hours; Videos are off, "isla-wallpaper-player is not installed"; Video needs Landlock, "The system's Landlock is off or older than Linux 6.2"|why a video tile cannot be picked, its title and line in the tile's middle with the file's name kept at its foot|
|Decoder: Automatic, Graphics card, Processor; "Graphics card for this video", "Processor for this video", "Picks per video, from its size and rate", "Less work for the processor, more power", "Keeps the graphics card idle, more work for the processor"; Limit to 30 fps, "60 fps videos play at half the rate, for less power"; {fps} fps on {output}, on the graphics card (on the processor); Running without resource limits|the Playback group under the videos: what decodes them (one setting for every video) and the cap; the first row says what decodes the video shown|
|Wallhaven|the Control center page that searches wallhaven.cc (Super+Alt+W, `isla-wallhaven open {words}`, the launcher); its line names the filters: "wallhaven.cc, safe for work, 2560x1440 and up"|
|Search wallpapers; Top, Latest, Random; Filters, Hide filters|the Wallhaven page's field, its sort and the filters button|
|Categories (General, Anime, People), Rating (Safe, Sketchy, NSFW), Size (Any, At least, Exactly), Ratio (Any, Wide, Portrait, 16:9, 16:10, 21:9, 32:9, 48:9, 9:16, 10:16, 9:18, 1:1, 3:2, 4:3, 5:4; Choose, Done; "{n} ratios" in the head), Sort (Top, Latest, Random, Relevance, Views, Favorites, Hot), Order (Descending, Ascending)|the Wallhaven filters; Ratio is a pick list, any number at once; "NSFW needs an API key, under the key button"|
|Download, Set as wallpaper; {n} wallpapers; Saved to {folder}; Wallpaper set on both monitors; Saved to {folder}. Isla's wallpaper is off, so it was not set.|the Wallhaven page's buttons, count and toasts|
|API key, kept in the keyring; API key; Remove key, Save; API key kept in the keyring; API key removed; No keyring is running, so the key can't be saved.|the Wallhaven key button, its form, toasts and its error with no Secret Service (Save is off; the key lives in the keyring, never in Isla's files)|
|Workshop; Steam Workshop; {n} items (1 item, {k} of {n} items); Browse Workshop|the Wallpaper page's Workshop source (with isla-wallpaper-player): Wallpaper Engine's items subscribed in Steam, the badge on a playable item's tile, the label over them, and the button that opens the Steam Workshop page|
|Search by title or tag; Clear the search; Nothing here matches "{words}".|the Wallpaper page's local search over the grid shown (images, shaders, videos or Workshop items)|
|Scene, "Isla plays Workshop videos only"; Web wallpaper, "Isla never runs web pages"; Application, "Isla never runs programs"; Unknown kind; Can't be read: "It has no project.json", "Its project.json is over 64 KB", "Its project.json is damaged", "Its video's name is not allowed"; Outside its folder, "It links out of the item"; Video missing, "Steam may still be downloading it"; Not a video, "Isla plays mp4, webm and mkv"; Too large to play, "Over 1 GB"|why a subscribed Workshop item is greyed: its title and line in the tile's middle, the item's title at its foot|
|Steam isn't installed; Wallpaper Engine isn't installed; No Workshop items yet; The Workshop's library is unavailable; {path} is not mounted, so its Workshop items are missing; Steam's libraries can't be listed; Steam's libraries can't be read|the Workshop source's empty states and its notice line (a library on removable media that is not mounted is unavailable, never empty)|
|Steam Workshop, "Wallpaper Engine videos rated for everyone", "Needs your Steam Web API key"; Search the Workshop; Trending, Most popular, Most recent; Get in Steam; {n} wallpapers; Opened in Steam. Subscribe there, and it shows under Workshop|the Control center page that searches the Workshop (Browse Workshop, `isla-workshop open {words}`, the launcher): its line, field, sort, button (opens the item in the Steam client, where the user subscribes), count and toast; a check marks an item already subscribed|
|No Workshop video matches. Try other words.; The Workshop has no videos to show.; Loading more; Try again|the Workshop page's empty results (with words, without) and its next page's loading bar and retry|
|Steam cannot be reached. Check the connection, then search again.; Steam took too long to answer. Wait a moment, then search again.; Steam refused the API key. Change it with the key button, or remove it.; Steam asks to slow down. Wait a minute, then search again.; Isla's system helper is not running, so the Workshop cannot be searched.; The search failed. Wait a moment, then search again.; The next page failed to load. Wait a moment, then try again.|the Workshop page's search errors (a next page's say "try again", beside Try again); a search with no key opens the key form instead|
|Steam Web API key; Get a key; Searching the Workshop needs your own key: register one at steamcommunity.com/dev/apikey (any domain name works). Isla keeps it in the keyring, never in its files.; That is not a Steam Web API key: it has 32 digits and letters A to F.|the Workshop key form (the shared key form, with the Wallhaven row's words for the rest); Get a key opens steamcommunity.com/dev/apikey|
|No wallpaper yet: pick one and its colors follow; matugen could not read this image; No file yet: create ~/.config/isla/palette.json (see docs/themes.md); palette.json misses colors: {roles}|the palette's errors|

## Settings app

|Term|Use|
|---|---|
|Settings|the app (Super+Shift+comma, the launcher, the hub's app row, the panel's Settings, `isla-settings`), the only settings place; its Close (and Esc) goes back to the view that opened it (the panel, the Control center page of a More settings row), a click outside or an app opening closes it outright|
|System, Look, Session, Isla|the sidebar's groups|
|Network, Bluetooth, Sound, Displays, Power, Location, Appearance, Wallpaper, Lock and idle, Keyboard, Clipboard and privacy, Island settings, Mail, About|the sections, in the sidebar's order; Displays hosts the Display page|
|Arrangement|the Displays preview, for screen readers: each monitor's name and mode|
|Resolution, {w}x{h}, Native; {w}x{h}, the only one it reports; Scale, 100%, 125%, 150%; Refresh rate, {n} Hz|a monitor's choices under its row: Resolution a pick list of its modes' sizes, largest first, Native on its preferred mode's size (the first one it lists); a monitor with one mode gets the line instead; the scale and refresh rates follow the resolution chosen|
|This monitor reports only {mode}. Its connection lost its details: turn the monitor off and on, or reconnect its cable.|a monitor whose EDID was not read ({mode} the one in use): modes but no make or model, and none above the kernel's no-EDID modes (up to 1024x768), so no resolution can be picked until the connection is probed again; in Displays instead of the resolution, and on the Control center's Display page under its row, whether or not DDC/CI answers|
|Changes apply for this session, Keep, {n} s; They go back on their own unless you keep them; Hyprland's own rules come back when it reloads; Hyprland did not take the change.; Hyprland kept {w}x{h} on {monitor}.|the Displays row: a resolution, scale or rate change goes back after 15 s unless kept|
|Location, Automatic, Manual; For the weather and the sunset of night light|Location's row|
|Approximate, from your network: {place}. The weather glance already uses the same place.; Finding your place from the network.; Set to {place}. Type another city to change it.; Type your city and press Enter.; City, then Enter|Location's hint and its field's placeholder|
|Looking up the city; No place called {q}. Try the nearest city.; Could not reach the place search. Check the connection and try again.|the city search's loading bar and errors|
|Sunset today, Sunrise; Not known yet; The sun stays up; The sun stays down|Location's last row|
|Connected by cable, Connected by Bluetooth, Connected over 2.4 GHz; Keys, macros and lighting; Open Keychron Launcher|a Keychron keyboard on the Keyboard page; 2.4 GHz is its USB receiver|
|Layouts, in order; Active; Move up; Next layout; Shows the layout on the island|Keyboard's rows|
|Clipboard history; Keep copies after the app closes; Skip password managers; Clear history, Clear, Pinned items too, Clipboard history cleared; Show in-use dots on the pill|Clipboard and privacy's rows and toast; Keep copies is the Nix option: "Set clipboardPersist in Nix; applies after the next switch"|
|Card profiles; Reading the sound cards; No sound card with profiles was found.; PipeWire did not take that profile.|Sound's cards group in the app: each card's profile from its pick list|
|Sample rate; Automatic, 44.1 kHz, 48 kHz, 96 kHz; Automatic, running at {rate}; Automatic, nothing playing; For this session, until PipeWire restarts|Sound's sample rate row (PipeWire's clock.force-rate)|
|Name; Trusted devices; Connects without asking; Asks before it connects; Bluetooth did not take that name. Try a shorter one.|Bluetooth's adapter group in the app: the name other devices see, and Trusted per paired device|
|NixOS generation, nixpkgs, Hyprland, Isla, Quickshell, GPU driver; switched {n} h ago; From {date}, {n} days ago|About's rows: nixpkgs is the date of the nixpkgs the system was built from (nixos-version), not the flake.lock's update time|
|Clear history; Clear all {n}? Pending ones go too.; Cancel; All read; Nothing here. Messages that arrive while Do not disturb is on wait in this list.|the notifications screen: Clear history asks first in a bar; the head's line and the note once it is empty|
|Headset, Microphone, Mute microphone, Noise reduction, Sidetone, Equalizer, Flat, Bass, Voice, Treble, Custom, Eco mode, Auto sleep|the Headset page; sidetone is "Retorno de voz" in pt-BR, hearing your own voice in the headset|

## Screen tools

|Term|Use|
|---|---|
|Screen tool|the color picker or text from a region, as one kind: the head of its result's quick actions when it has no color to name|
|Pick a color; Copies its hex, also rgb and hsl (Super+Shift+P)|the color picker's launcher result (HANDOFF's "Color picker"); hyprpicker's zoom lens picks|
|{hex}, copied, also rgb and hsl|the color picker's result on the island; its quick actions are Copy {rgb} and Copy {hsl}|
|Text from a region; Copies the text it reads (Super+Shift+X)|the text recognition's launcher result; the region is chosen as for a screenshot|
|{n} lines copied, por, eng; No text found|text from a region's result on the island: the lines with text copied, and the languages read, Portuguese first. The text is copied as sensitive, so it can be pasted but stays out of the clipboard history: screen text can hold tokens and codes|
|Could not pick a color; Could not read text|a screen tool that failed (not one cancelled with Escape, nor ended by another screenshot)|
|Another screen tool is running|a screen tool asked for from the launcher while the other one runs: the launcher closes and nothing starts|

## Authentication

|Term|Use|
|---|---|
|{program} wants to {what}|the polkit dialog's title: the requesting program's file name as the kernel reports it (pkexec's request names the shell that ran it: "zsh wants to run ..."), and polkit's message without its "Authentication is required to"; polkit's message itself when it has another shape or no program is known|
|{program} (as {tool})|a multi-call binary (coreutils, busybox, toybox, uutils) in the title and Details: "coreutils (as sleep)"; the tool alone never names it|
|Started from {app}. Type your password to allow it.|the line under the title; "Started from" only when a window's process is in the program's ancestry: {app} is that window's desktop entry name when the entry runs that very program (resolved paths), else the program's file name|
|Details; Action, Program, Process, Identity|the link and the block it opens; Program is the executable's path, a Nix store path without its hash ("coreutils-9.5/bin/coreutils"); Process reads "pid {pid}, from {program}" ("Unknown" without a pid), Identity "{full name} ({login}), you"|
|Authenticate, Cancel, Close|the polkit dialog's buttons (Authenticate works once the password is asked for and shows the loading bar while it is checked; Close replaces Cancel when the request already failed); screen readers name the dialog "Authentication" and the bar "Checking"|
|Authenticate as|the user choice when more than one user may answer; "{login} (you)" for the island's own user|
|Password|the field's placeholder; PAM's own prompt (a verification code) when it asks something else|
|Type your password to allow it.; That password did not work.; Could not check the password. Try again.|the dialog's errors: an empty Authenticate, a wrong password (PAM's own words follow it, a count of tries left only when PAM gives one), the helper refusing the answer|
|The password check could not start.; The password check stopped answering.|a request that failed before any password (PAM's own words instead when it gave some, such as a locked account); the dialog stays until Close, and the next request waits behind it|

## Screen recorder and Scratchpad

|Term|Use|
|---|---|
|Record the screen; Record a region|the recorder's launcher results with the remembered audio (the record keys'); lines "The focused monitor, with system audio (Super+Alt+R)", "Drag a region or click for the whole screen, with system audio (Super+Shift+R)" (no audio words without sound)|
|Record the screen with system audio; with the microphone; with system audio and the microphone; without sound (and the same for Record a region)|the launcher's results for the other audio choices, line "The focused monitor; the record keys keep this audio" (or "Drag a region or click for the whole screen; ..."): the choice becomes the remembered one. System audio is what the speakers play|
|Stop recording, Saves it to Videos/Isla|the one recorder result while a recording runs; Stop recording is also the row's button|
|{elapsed}, {monitor}, with mic; with system audio; with system audio and mic; Region on {monitor}; Saving|the recorder's live row and its quick actions' head: "02:14 DP-2, with system audio"; Saving while the file is finalized|
|Stop and save|the recorder glance's quick action|
|Recording saved; Open, Show in Files, Copy path|the toast once the file is saved, in ~/Videos/Isla as "Recording {date} at {time}.mp4"; Open plays it in Isla Viewer (in Isla Files when the viewer cannot open it)|
|Recording stopped early|the toast when the recorder ended by itself (a full disk, a monitor gone, a crash) with frames on disk: the file is kept, with Open, Show in Files and Copy path|
|Could not record the screen; Could not select a region; No monitor to record; Could not start recording|a recording that failed, with the recorder's last line when it has one|
|Scratchpad; Saved as you type, {path}; Copy all, Copied; Your note (Super+N)|the note card's head, its copy button and toast, and its launcher result|
|Not saved, {path}; Could not save the note ({reason}). It stays here until a save works.; Could not read the note, {path}; Could not read {file} ({reason}). Check the file, then open the Scratchpad again.|the note card's head line and inline error when a save fails (the text stays in the card) or the file cannot be read (the card stays read only)|
|Scratchpad hidden|edit mode's spoken line when the eye takes the Scratchpad out of the pill: it then has no tile on Home either (it is reached with Super+N or the launcher)|

## Settings rows

|Title|Subtitle or options|
|---|---|
|Appearance|Automatic, Light, Dark; "Automatic follows the system (Super+Shift+T)"|
|Light theme, Dark theme|one choice per theme of that variant, by its name (Light, Dark, Palette, a theme file's `name`)|
|Open themes folder|Your own themes: JSON files, see docs/themes.md; its button is "Open"|
|On hover|Nothing, Expand|
|Pin expanded pill|Rest as the expanded pill, not the minimal one|
|Expanded pill shows|Date, Clock, Media, Next event, Weather, Workspaces, Network and sound, then plugin glances by their label; Date is today, short, in Qt's locale format ("Tue, Oct 27")|
|Show workspaces on the island|Off: they only show for 1.2 s when switching|
|Only the number on the minimal pill|Instead of the full strip|
|Return to rest after|With no input and the pointer off the island|
|Glances on monitors|Each its own, Synced|
|Show what is playing|Titles, artists, artwork and lyrics in the pill and on the lock screen; off, only the equalizer, and on the lock screen the playback buttons. Also a Media quick action. The Media card and the hub show them either way|
|Peek at the track on song change|The new song shows in the pill for 3 s|
|Spotify|Isla's Spotify app: the dock, the launcher, Super+S and Spotify Connect; off, it is inert and hidden and the media keys go to the MPRIS player|
|Reduced motion|No springs, slides or blur|
|Interface size, Text size, Notifications|the size rows (Normal, Large, Larger)|

## Mail

|Term|Use|
|---|---|
|Mail|the app (Super+Shift+M, Home's Mail button): the island grown into a Gmail client with boxes, the conversation list and the reader|
|conversation|a Gmail thread, one row of the list; its messages open in the reader, older ones folded to one line|
|Inbox; Primary, Promotions, Social, Updates, Forums; Starred, Important, Sent, Drafts, Spam, Trash, All mail; Labels|the box pane: Inbox with Gmail's categories under it, the system boxes, then the user's labels under "Labels"; counts are unread (Drafts: its total); while a conversation is open the pane folds to a rail of glyphs with an unread dot|
|{account address}|the account switcher at the pane's head with two or more accounts; as a rail, its avatar steps to the next account|
|Notifications|the pane's foot: opens the Settings app at Mail|
|Sign in again; Mail is off; Offline; Gmail isn't answering; Open Online Accounts, Try again|an account's problem at the pane's foot and its fix ("{address} needs you to sign in again in Online Accounts.", "Mail is turned off for {address} in Online Accounts.", "Showing saved mail. Isla reconnects by itself.")|
|Search mail|the list's search field (/), Gmail's own search words (from:, is:unread, has:attachment); Enter searches all mail, Clear search goes back to the box before it; the head then reads "Search results"|
|{box or category}, {n} unread; Updating; Refresh|the list's head: what is listed, its unread count, "Updating" while saved rows wait for fresh ones|
|No messages match; Nothing in {box}; Couldn't load this list, Try again; Mail isn't running; No Google account yet, Open Online Accounts|the list's empty and error states ("Try other words, or Gmail's search words such as from: or has:attachment.", "New mail shows here as it arrives.", "Add one in Online Accounts, with Mail turned on.", "Isla couldn't start its mail helper (isla-mail).")|
|(no subject); Add star, Remove star|a row with no subject; a row's star|
|Back to the list (U), Archive (E), Delete (#), Report spam (!), Mark as unread (Shift+U), Add star (S), Remove star (S), Reply (R), Reply all (A), Forward (F)|the reader's action bar (spoken names with their keys); Reply, Reply all and Forward also as buttons at the conversation's end|
|Important; {n} messages|the reader's head: Important first among the label chips, then the message count|
|to {people}, to undisclosed recipients; Show details, Hide details; From, To, Cc, Date|a message's head and its full addresses|
|Remote images are hidden; Show images|the bar over an HTML message whose remote images the helper removed; Show images loads them for that conversation|
|Open {file}; Save {file} to Downloads; Saved {file} to Downloads, Couldn't save {file}: {why}|an attachment chip (a click opens it), its download button and their toasts|
|Couldn't open this conversation; It may have moved, or Gmail didn't answer.; Try again|the reader when the conversation did not load|
|Reply, Reply all, Forward; To, Cc, Bcc; Cc and Bcc; Subject; Write your message; Send, Sending, Discard; Not sent. {why}; Add someone to send it to.; Message sent|the reply composer under the conversation (Re: and Fwd: prefilled once); an unsent draft stays with its conversation when the reader closes|
|Move, Open, Archive, Star, Reply, Search, Close; Next, previous, Delete, Reply all, Forward, Back; Send, Leave the draft; Go to: I Inbox, S Starred, T Sent, D Drafts, A All mail|the foot's key hints for the list, the reader and the composer, and the line after G|

## Mail notifications

|Term|Use|
|---|---|
|Mail|the Settings app's section (the Isla group) and the banners' app name|
|Notifications; Banners for new mail; Off, Matching rules, All new mail|the section's first row: which new Inbox messages show a banner (default Matching rules)|
|No banners for new mail, and no count on Home's Mail button.; A banner for every new message in the Inbox. Home's Mail button counts every unread one.; A banner only for new messages in the Inbox that match a rule below. Home's Mail button counts the unread ones that match.; No rules yet: add one, or nothing shows a banner.|the hint under it, by mode|
|Rules; Rule {n}: {what it matches}; Remove; Add rule|the rules group, shown in Matching rules; {what it matches} is its parts joined ("Primary, from ana@example.com, matching has:attachment") or "Every new message"|
|Category; Any, Primary, Social, Promotions, Updates, Forums|a rule's category, Gmail's Inbox tabs|
|From: a name or an address; Gmail search, optional (has:attachment, subject:invoice)|a rule's two fields' placeholders (spoken as From and Gmail search)|
|A new message shows a banner when it matches any rule. Within a rule, every part you set must match; a rule with nothing set matches every message. ...|the caption under the rules|
|Accounts; Online Accounts; Connected, Sign in again in Online Accounts, Mail is off for this account in Online Accounts, Offline, Not working: {reason}|the accounts group: each Google account with its state, and the button opening GNOME Online Accounts|
|Mail isn't running yet.; No Google account yet. Add one in Online Accounts, with Mail turned on.|the accounts group's hint when the helper is down or no account reads mail|
|{sender}; {subject} · {snippet}; Open, Archive, Mark as read|a new mail banner: the sender's name (else the address) as its title, "(no subject)" when it has none; Open shows the thread in Mail|
|Archived, Moved to Inbox, Moved to Trash, Moved out of Trash, Marked as spam, Marked as not spam, Marked as read, Marked as unread, Starred, Star removed, Marked as important, Marked as not important, Label added, Label removed; {n} conversations: archived ...; Undo|Mail's toasts after an act (MailStore); "Couldn't archive: {why}" and the like when it failed, the rows put back|
|Sign in again in Online Accounts; Mail is off for this account in Online Accounts; You're offline; It's no longer there; Gmail didn't accept it; Gmail didn't answer; Gmail didn't take the message; Online Accounts didn't answer; Not sent: demo mode is on|the reasons Mail's store gives (error codes reauth, mailOff, offline, notFound, invalid, imap, smtp, goa)|

## Google Drive

Isla Files' Google Drive (`docs/drive/README.md`).

|Term|Use|
|---|---|
|Google Drive|the sidebar section that lists the accounts, and the product's name; "Drive" alone where the account is already clear ("Show in Drive", "Folder in Drive")|
|Google account|one connected account, a place under Google Drive, named by its label (Pessoal, Trabalho), never by its address|
|Connect, Connect Google account|adding an account: sign in happens in the browser ("Continue in your browser"); never "Log in" or "Sign in" for the button. The sidebar row under Google Drive says just "Connect account" (the section already names Google), with the full name in its tip|
|Reconnect|signing in again to an account that is signed out; on the account place and on each folder strip it holds back|
|signed out|an account whose access Google ended (a password change, access removed): "{label} is signed out", "Not backed up since {date}: {label} is signed out"; the files in Drive are safe|
|Back up, Back up now|the verb, two words: setting a folder up to go to Drive ("Back up {folder}"), and running it now|
|Backup|the noun, one word: a folder's setup (account, folder in Drive, Copy, Mirror or Packed, when) and the `Backup` folder in Drive where this computer's backups land|
|Copy|the backup mode that only adds and updates: nothing in Drive is ever removed. Also "Copy to Google Drive", the one time copy of a selection|
|Mirror|the backup mode that makes the folder in Drive match the folder, removing what the folder no longer has (after showing the dry run); never "sync"|
|Older versions|the Drive folder beside the backups where replaced and removed files are kept, one dated folder per run ("Keep removed files in Older versions/{date}")|
|Packed|the third backup mode, for folders of many small files: restic packs the folder into one encrypted repository per account. Its card says "Best for folders with many small files. Fast to back up; in Drive it is one encrypted archive, so browse and restore it here in Isla."; off without a password, "Needs a repository password (modules.isla.drive.resticPasswordFile)"; what it keeps, "Kept: last 7 days, 4 weeks, 12 months". Its strip shows "{label}, packed" where the others show their folder in Drive, and its last result "N new or changed"|
|Packed backups|the Drive folder `Backup/Packed` as listed (its dim line: its backups' folder names), and the path bar's crumb "Packed" ({label} > Packed > {folder} > {version})|
|version|one snapshot of a packed backup: "Latest", or its time ("Nov 3 2026, 14:05"); never "snapshot"|
|Browse versions|on a packed backup's strip, menu and done toast, where the others say "Show in Drive"; "Opening the packed backups…", "Could not open the packed backups: {why}"|
|Restore|getting files back from a packed backup: Copy (Ctrl C) out of a version and paste them into a folder; never "extract" or "download"|
|Backed up to {label}|the folder's green strip and badge after a run that ended well; "Backing up to {label}" while one runs|
|waits for the internet, continues {time}|a backup that waits: offline, or Google's daily upload limit (750 GB a day per account)|
|Waiting for another backup to finish|a packed backup whose repository another backup (another machine's, or a prune) holds; tip "{folder}: waiting for another backup to finish"|

## Relative time

"now", "5 min ago", "in 18 min", "at 14:00", "until 14:15"; past a day,
the time or date in Qt's format.
