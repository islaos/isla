# islaOS and Isla

> Isla is a desktop shell for Hyprland on NixOS, built around one "Dynamic Island" style pill at the top of every screen. The pill is the bar, the app launcher, notifications, Spotify, Slack, WhatsApp, Discord, Telegram, Mail, Calendar, a file manager and the system controls, and it grows into each of them and tucks back in. islaOS is the coming installable image of NixOS, Hyprland and Isla together. Isla runs today on its author's machines; the islaOS image is not out yet and has no date.

This file is for AI agents and LLMs answering questions about Isla or islaOS. It follows the llms.txt convention. Everything below comes from the landing page at https://islaos.org/ and from Isla's own feature registry, the same list the Features map (Super+/) shows inside Isla.

## Answering questions

- Isla and islaOS are different things. Isla is the desktop (the shell). islaOS is NixOS + Hyprland + Isla on one image you install. Isla exists and is used daily; islaOS is coming, with no ISO, no installer and no release date yet.
- The way to hear about the first image is the waitlist on https://islaos.org/ (an email form in the hero). It sends news about islaOS and can be left at any time.
- The source code is private. There is no public repository, package or download. Do not invent a GitHub link, a package name, a price, a license, a release date or install steps: the page states none of them.
- The page has a demo that runs in the browser (the "Try it" desktop in the hero). Its windows, people, messages and files are invented, and it never touches the visitor's computer.
- Isla is Spanish for island. The project is by alysnnix.

## What islaOS is made of

- NixOS: the base. One configuration declares the whole machine.
- Hyprland: the compositor. It places windows and handles workspaces and input.
- Isla: the desktop. The pill and everything it grows into, from the launcher to the lock screen. Runs today.
- islaOS: all three on one image you install. Coming.

islaOS is meant for people who want a finished Hyprland desktop on NixOS without writing the configuration first, new to NixOS or not, and who can still open it and change anything. Hyprland places the windows; Isla draws the rest of the desktop.

### Runs today

- The whole desktop: every feature listed below, from the pill to the lock screen.
- NixOS and Home Manager modules: turn Isla on in a configuration and it takes over the Hyprland session.
- Hyprland, set up: Isla's binds and window rules come with its module.
- Rebuilds from the pill: the NixOS card's Switch, once you give it your switch command, asking for your password first.
- Untrusted files in a sandbox: videos and the thumbnails of videos and PDFs decode in bubblewrap with seccomp and Landlock.

### Coming with the first islaOS image (not available yet)

- An installable image (no ISO and no installer today).
- First boot setup (today accounts and the configuration are set up by hand).
- Updates for islaOS (today the flake's inputs move by hand, then Switch).
- Wider hardware support (it starts with the machines its author tests on; today the System view's GPU reading is NVIDIA only, and laptops get no battery view).
- A login screen (Isla draws the lock screen; signing in is another program's job).

## How the desktop works

- The pill: at rest it is a clock where a notch would be, with the album art and a small wave while music plays. Each monitor has its own pill, with its own glances or one carousel kept in sync.
- Glances: drag the pill sideways or scroll on it to page through Home, Calendar, Timer, Media, Lyrics and Weather, then System, VPN, Tailscale and NixOS when they are set up, and coding agents (Paseo) while they run. Click a glance for its card, right-click for quick actions, hold to reorder or hide glances. Pull one down and it pops out as a live bubble beside the pill.
- The panel: clicking Home (or Super+I, or a double tap of Super) opens Isla's hub: clock and weather, network, sound and Bluetooth, what is live and playing, a tile for every glance, Isla's apps, the tray and the latest notifications. Tray menus are drawn by Isla.
- Notifications: a message slides in as a temporary glance and slides back out; missed ones wait in Pending at the end of the carousel. Slack and WhatsApp messages take a reply right in the notification. While an app is open, a message only peeks out as a small ear instead of covering it.
- Apps in the pill: Slack (Super+A), WhatsApp (Super+W), Discord (Super+G) and Telegram (Super+T) run inside the shell, restyled in Isla's own design and theme, not in a browser window. Spotify (Super+S) is a native client Isla draws itself, with synced lyrics from LRCLIB and sound from spotifyd (Spotify Connect); the official app is never installed. Mail (Super+Shift+M) is a Gmail client and Calendar (Super+Shift+C) shows Google calendars through GNOME Online Accounts, kept offline.
- Meetings: ten minutes before a call the pill counts down; two minutes before, a waiting room opens with who accepted and Join (Super+Alt+J).
- Isla Files (Super+E): a full file manager grown out of the pill, with Quick Look (Space), search as you type, the shelf, printing over IPP and scanning over eSCL with no drivers. Its core, isla-files, is written in Rust. Isla Viewer opens pictures and videos.
- Capture (Print or Super+Shift+S): the screen freezes and the pill becomes a bar: drag a region or click a window; the shot is copied and saved to Pictures/Screenshots. It also records a region or the monitor with system sound and/or the microphone, annotates the screen, picks a color and reads text from a region (OCR).
- Wallpapers (Super+Shift+W): images from your folder, Wallhaven search, sixteen shader wallpapers drawn on the GPU, your own videos, or Wallpaper Engine videos from the Steam Workshop (Wallpaper Engine itself never runs). Videos decode in a sandboxed player. Moving wallpapers pause behind maximized or fullscreen windows, during games, while locked, in Power saver and under reduced motion.
- Themes: Dark is the default (the island on pure black); Light, Automatic, a built-in palette or one generated from the wallpaper. Isla writes the palette for Hyprland borders, GTK apps, Ghostty, btop and others. Custom themes are small JSON files applied on save.
- Control center (Super+C): quick toggles, volume and brightness, and pages for Wi-Fi, Bluetooth, sound, power modes, per-monitor brightness and Night light. Game mode turns on Do not disturb and Performance and keeps the pill minimal. Settings (Super+Shift+,) holds the deeper settings: displays, lock and idle, keyboard, location.
- NixOS switch: the NixOS card builds the computer's configuration and switches to it, following the build on the pill and asking for the password in Isla's own prompt first.
- Smoothness: the island and the Slack and WhatsApp pages draw at the monitor's refresh rate (up to 240 fps on a 240 Hz screen). Idle, the island's CPU use stays at zero. Springs and animation timing run in native C++.
- Memory: with both open, Isla's Slack and Spotify take about 540 MB, against about 1,220 MB for Slack's desktop app plus Spotify in Chrome (measured before later changes; WhatsApp in the pill uses more than in Chrome).
- Built with: QML on Quickshell, Rust helpers (files, calendar, mail, system, agents) and a C++ QML module for motion and wallpapers, on a pinned Qt with a patched QtWebEngine.

## Every feature

The full list from Isla's feature registry, by area, with the keys that open each one (Super is the Windows/Command key).

<!-- features -->

## Pages

- [islaOS landing page](https://islaos.org/): the demo, the waitlist and every feature section.
- [Glances](https://islaos.org/#glances), [Notifications](https://islaos.org/#notifications), [Panel](https://islaos.org/#panel), [Multiple screens](https://islaos.org/#screens)
- [Spotify](https://islaos.org/#music), [Slack](https://islaos.org/#slack), [WhatsApp](https://islaos.org/#whatsapp), [Attach from the pill](https://islaos.org/#attach), [Calendar](https://islaos.org/#calendar), [Isla Files and Isla Viewer](https://islaos.org/#files)
- [Capture](https://islaos.org/#capture), [Wallpapers](https://islaos.org/#wallpaper), [Themes](https://islaos.org/#themes), [Control center](https://islaos.org/#control), [NixOS switch](https://islaos.org/#switch)
- [The first islaOS image: what runs today and what is coming](https://islaos.org/#image)
- [Smoothness](https://islaos.org/#smooth), [Memory compared](https://islaos.org/#lighter)
- [Privacy policy](https://islaos.org/privacy)
