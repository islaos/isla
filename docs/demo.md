# Demo mode

Demo mode is for screen recordings of the real session (the landing page
video): the island, Slack, WhatsApp, the calendar and Files keep their
layout, colors and motion, but nothing personal is readable. It is never
saved: every start of the shell is off.

## Switching it

- Super+Alt+P (`modules/hyprland.conf`).
- Island settings, "Demo mode", with "Hide music too" under it (that one
  is saved, it is only a preference).
- `isla-demo on|off|toggle|status`, or the IPC behind it:
  `qs -c isla ipc call isla demo on|off|toggle|status`.

Switching logs `isla: demo mode on` (or `off`) and shows the demo OSD
("Demo mode On") for 1.6 s. Nothing else on screen says it is on, so
switch it before the recording starts.

## What it hides

`shell/services/demo/Demo.qml` is the switch every part reads.

- Slack, WhatsApp, Discord and Telegram: WebApp sets the class
  `isla-demo` on the page's `<html>`, which turns on each app's demo
  partials (Slack's `web/css/demo/`, the others' `web/css/demo.css`, last
  in the cascade; Discord's and Telegram's also blur their sign-in QR
  code):
  text gets a soft blur, pictures of people and workspaces become plain
  discs and media a heavy blur, so message text, names, conversation and
  channel names, previews, search results, threads, attachments, profile
  cards and the workspace's name and icon are unreadable while layout,
  colors, hovers and motion stay. The page stays usable. The composer is
  blurred too, even focused (both apps focus it on every conversation, so
  a draft would show): type blind. The island's Slack workspace rail
  shows invented initials and no icons.
- Notifications: every real notification is held back while demo mode is
  on, critical ones too (as Do Not Disturb would, without turning the
  Do not disturb switch or its glyph on, so the pill looks as usual and
  the saved switch is never touched). Where real ones are listed (panel,
  notifications screen, Pending) they read as the app's name and "New
  message", without the sender's picture or action buttons. Turning demo
  mode off shows them as they are.
- Calendar: invented titles, people, places, Meet codes, calendar names
  and account addresses (`apps/calendar/store/disguise.js`) on every
  calendar surface, stable per event; Join still opens the real meeting.
  Writes (RSVP, create, edit, delete, undo) are refused with "Not saved:
  demo mode is on", so invented text never reaches the real calendar.
- Files: file names, thumbnails, paths, previews and the names in its
  sheets, toasts and the attach picker are blurred
  (`apps/files/widgets/DemoBlur.qml`), except in `~/Demo` and below it.
  Make that folder and fill it with presentable files to record Files
  with readable names; Isla never creates it. Standard places (Home,
  Recent, the XDG folders, Trash) stay readable, drive labels do not.
- Music stays readable unless "Hide music too": then the island names no
  song, artist, cover, lyrics or Connect device (the Spotify app's own
  view still does, keep it closed).

Not covered: Slack huddle participants in the island's call glance, the
Spotify app view, and anything outside Isla (other windows, Noctalia).

## Fake notifications

`isla-demo notify slack|whatsapp|discord|telegram|calendar|generic` (IPC `demoNotify`)
posts an invented notification (`shell/services/demo/fakes.js`: Ana
Souza, #design, Beach trip, Daily standup ...), cycling through each
kind's list. Fakes show even in demo mode and Do Not Disturb, as a
glance, an ear while the island is busy, a banner and in the history.
Their Reply always answers "Sent" without sending anything, and so does
any reply while demo mode is on. A click opens the app the fake names.

## Recording

```bash
isla-demo on
wf-recorder -o DP-4 -D -r 60 -c libx264 -p crf=16 -p preset=slow -x yuv420p -f ~/Videos/isla-demo.mp4
isla-demo notify whatsapp   # during the take, from another terminal or a bind
```

`-o` picks the monitor, `-D` and `-r 60` give a constant 60 fps file
even when nothing moves (the island animates at the monitor's rate,
`-r` resamples it), `crf=16` keeps the island's thin text sharp. Stop
with Ctrl+C. Check the take before publishing it: the blur hides text,
not the shape of a conversation.
