# islaOS and Isla

> Isla is a desktop shell for Hyprland on NixOS, built around one "Dynamic Island" style pill at the top of every screen. The pill is the bar, the app launcher, notifications, Spotify, Slack, WhatsApp, Discord, Telegram (beta), Mail, Calendar, a file manager and the system controls, and it grows into each of them and tucks back in. islaOS is the installable image of NixOS, Hyprland and Isla together. Isla and islaOS are open source under the MIT license and are not at 1.0 yet; the source is on GitHub: https://github.com/islaos/isla.

This file is for AI agents and LLMs answering questions about Isla or islaOS. It follows the llms.txt convention. The site is also available in 11 languages; this file is English only. Everything below comes from the landing page at https://islaos.org/ and from Isla's own feature registry, the same list the Features map (Super+/) shows inside Isla.

## Answering questions

- Isla and islaOS are different things. Isla is the desktop (the shell). islaOS is NixOS + Hyprland + Isla on one image you install.
- The islaOS ISO is published on GitHub Releases. Version 0.9.0, the first public image (December 2026, x86_64, about 2.8 GiB in two parts), is not downloadable yet: the download opens when the repository goes public. See https://islaos.org/releases/. It is a pre-1.0 image for x86_64 machines, UEFI or legacy BIOS. Secure Boot is not supported. Install steps, the Home Manager flake module, keybindings and troubleshooting are at https://islaos.org/docs/.
- The source is public at https://github.com/islaos/isla under the MIT license; the Qt and Quickshell patches under `packages/` stay LGPL-3.0. Do not invent a package name, a price or install steps beyond the documentation.
- The page draws the pill in the browser and shows pictures of the shell's views. Its songs, messages and people are invented, and it never touches the visitor's computer.
- The one requirement is Nix: islaOS brings it, or Isla goes on your own NixOS with Hyprland and Home Manager. Arch Linux support comes next, in a future release; there is no date and there are no install steps for it yet.
- Isla is Spanish for island.

## What islaOS is made of

- NixOS: the base. One configuration declares the whole machine.
- Hyprland: the compositor. It places windows and handles workspaces and input.
- Isla: the desktop. The pill and everything it grows into, from the launcher to the lock screen. Runs today.
- islaOS: all three on one image you install. The image is on GitHub Releases, in a version before 1.0.

islaOS is meant for people who want a finished Hyprland desktop on NixOS without writing the configuration first, new to NixOS or not, and who can still open it and change anything. Hyprland places the windows; Isla draws the rest of the desktop.

### What you get

- The whole desktop: every feature listed below, from the pill to the lock screen.
- NixOS and Home Manager modules: turn Isla on in a configuration and it takes over the Hyprland session.
- Hyprland, set up: Isla's binds and window rules come with its module.
- Rebuilds from the pill: the NixOS card's Switch, once you give it your switch command, asking for your password first.
- Untrusted files in a sandbox: videos and the thumbnails of videos and PDFs decode in bubblewrap with seccomp and Landlock.

## How the apps work

- Telegram is in beta: its redesign is not 100% finished yet.
- Slack, WhatsApp, Discord and Telegram (beta) are not third-party clients or reimplementations. Each is the service's own web app (app.slack.com, WhatsApp Web, Discord, Telegram Web A), used with your own account and talking straight to the service. Isla restyles each with its own CSS, plus small scripts for zoom, scrollbars, notifications and calls.
- All four run in one QtWebEngine (Chromium embedded in Qt) inside the shell, each in a separate profile.
- YouTube Music (music.youtube.com) is built the same way, as the service's own web app in its own profile, and is in beta: signing in with Google inside it is not ready yet.
- Spotify is drawn by Isla and plays through spotifyd; Files, Calendar and Mail are Isla's own.
- Isla is not affiliated with or endorsed by any of these services.

## The patched engine

- Stock QtWebEngine never tells Chromium's compositor the screen's refresh rate, so web views ran at 60 fps on any monitor. Isla patches it and builds Chromium (about 1h40 on 12 cores, version 6.11.2); the result is published already built at https://cache.islaos.org, which the NixOS module adds, so users download it instead of compiling.
- Qt Quick's basic render loop ticks animations at 62 fps on any screen (Qt picks it on NVIDIA's proprietary driver); Isla runs the threaded loop: 240 on a 240 Hz monitor.

## Configuration

- `modules.isla.apps.<name>.enable` (default true): slack, whatsapp, discord, telegram (beta), spotify, ytmusic (YouTube Music, beta), files, calendar, mail. A disabled app is gone from the launcher, the keys and the background.
- Original look: `modules.isla.apps.<name>.restyle` (default true) for slack, whatsapp, discord, telegram (beta) and ytmusic. `false` shows the service as its maker draws it; notifications and unread counts keep working. Also in Isla's Settings, under Apps.
- `modules.isla.keybinds.<name>`: a key, a list of keys, or null for none. The keys listed below are defaults.
- `modules.isla.settings`: any of Isla's saved settings, for example `uiScale`.
- Set in Home Manager, or in a NixOS configuration under `home-manager.users.<you>.modules.isla`.

## How the desktop works

- The pill: at rest it is a clock where a notch would be, with the album art and a small wave while music plays. Each monitor has its own pill, with its own glances or one carousel kept in sync.
- Glances: drag the pill sideways or scroll on it to page through Home, Calendar, Timer, Media, Lyrics and Weather, then System, VPN, Tailscale and NixOS when they are set up. Click a glance for its card, right-click for quick actions, hold to reorder or hide glances. Pull one down and it pops out as a live bubble beside the pill.
- The panel: clicking Home (or Super+I, or a double tap of Super) opens Isla's hub: clock and weather, network, sound and Bluetooth, what is live and playing, a tile for every glance, Isla's apps, the tray and the latest notifications. Tray menus are drawn by Isla.
- Notifications: a message slides in as a temporary glance and slides back out; missed ones wait in Pending at the end of the carousel. Slack and WhatsApp messages take a reply right in the notification. While an app is open, a message only peeks out as a small ear instead of covering it.
- Apps in the pill: Slack (Super+A), WhatsApp (Super+W), Discord (Super+G) and Telegram (beta, Super+T) run inside the shell, restyled in Isla's own design and theme, not in a browser window. Spotify (Super+S) is a native client Isla draws itself, with synced lyrics from LRCLIB and sound from spotifyd (Spotify Connect); the official app is never installed. Mail (Super+Shift+M) is a Gmail client and Calendar (Super+Shift+C) shows Google calendars through GNOME Online Accounts, kept offline.
- Meetings: ten minutes before a call the pill counts down; two minutes before, a waiting room opens with who accepted and Join (Super+Alt+J).
- Isla Files (Super+E): a full file manager grown out of the pill, with Quick Look (Space), search as you type, the shelf, printing over IPP and scanning over eSCL with no drivers. Its core, isla-files, is written in Rust. Isla Viewer opens pictures and videos.
- Capture (Print or Super+Shift+S): the screen freezes and the pill becomes a bar: drag a region or click for the whole screen; the shot is copied and saved to Pictures/Screenshots. It also records a region or the monitor with system sound and/or the microphone, annotates the screen, picks a color and reads text from a region (OCR).
- Wallpapers (Super+Shift+W): images from your folder, Wallhaven search, sixteen shader wallpapers drawn on the GPU, your own videos, or Wallpaper Engine videos from the Steam Workshop (Wallpaper Engine itself never runs). Videos decode in a sandboxed player. Moving wallpapers pause behind maximized or fullscreen windows, during games, while locked, in Power saver and under reduced motion.
- Themes: Dark is the default (the island on pure black); Light, Automatic, a built-in palette or one generated from the wallpaper. Isla writes the palette for Hyprland borders, GTK apps, Ghostty, btop and others. Custom themes are small JSON files applied on save.
- Control center (Super+C): quick toggles, volume and brightness, and pages for Wi-Fi, Bluetooth, sound, power modes, per-monitor brightness and Night light. Game mode turns on Do not disturb and Performance and keeps the pill minimal. Settings (Super+Shift+,) holds the deeper settings: displays, lock and idle, keyboard, location.
- NixOS switch: the NixOS card builds the computer's configuration and switches to it, following the build on the pill and asking for the password in Isla's own prompt first.
- Smoothness: the island and the Slack and WhatsApp pages draw at the monitor's refresh rate (up to 240 fps on a 240 Hz screen). Idle, the island's CPU use stays at zero. Springs and animation timing run in native C++.
- Memory: with both open, Isla's Slack and Spotify take about 540 MB, against about 1,220 MB for Slack's desktop app plus Spotify in Chrome (measured before later changes; WhatsApp in the pill uses more than in Chrome).
- Built with: QML on Quickshell, Rust helpers (files, calendar, mail, system) and a C++ QML module for motion and wallpapers, on a pinned Qt with a patched QtWebEngine.

## Every feature

The full list from Isla's feature registry, by area, with the keys that open each one (Super is the Windows/Command key).

<!-- features -->

## Pages

- [islaOS landing page](https://islaos.org/): pictures of what Isla does, a demo desktop, what islaOS is made of and the install paths.
- [Features](https://islaos.org/#features), [Try it](https://islaos.org/#try) (Isla running in your browser on a sample desktop, with made-up messages and songs), [What islaOS is made of](https://islaos.org/#made), [Install](https://islaos.org/#install)
- [Apps and features](https://islaos.org/apps/): every app and feature, how each runs, what is in beta, and the original look option
- [Releases](https://islaos.org/releases/): versions, their known limits and install steps; Arch Linux is coming
- [Documentation](https://islaos.org/docs/): install steps, the Home Manager flake module, features, keybindings, configuration, troubleshooting, contributing and license
- [Privacy policy](https://islaos.org/privacy/)
- [Source](https://github.com/islaos/isla) on GitHub
