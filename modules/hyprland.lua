-- Isla's Hyprland binds, window rules and layer rules, appended by modules/home.nix.
do
  local mainMod = "SUPER"

  -- WhatsApp calls, opened by the island's WhatsApp view.
  hl.window_rule({ match = { title = "^WhatsApp call$" }, float = true, center = true })
  -- Slack's own windows (huddles), opened by the island's Slack view.
  hl.window_rule({ match = { title = "^Slack window$" }, float = true, center = true })
  -- Discord's own windows, opened by the island's Discord view.
  hl.window_rule({ match = { title = "^Discord window$" }, float = true, center = true })
  -- Telegram's own windows, opened by the island's Telegram view.
  hl.window_rule({ match = { title = "^Telegram window$" }, float = true, center = true })
  -- YouTube Music's own windows, opened by the island's YouTube Music view.
  hl.window_rule({ match = { title = "^YouTube Music window$" }, float = true, center = true })
  -- The screen share picker (xdg-desktop-portal-hyprland's, isla-share-picker).
  hl.window_rule({ match = { title = "^Select what to share$" }, float = true, center = true })

  -- The floating camera (Super+Alt+C): on every workspace and over a
  -- fullscreen window, with no face of Hyprland's (the shell cuts its shape
  -- and fades it), keeping its ratio while resized. It never takes the
  -- focus by opening or by the pointer crossing it.
  hl.window_rule({
    match = { title = "^Isla camera$" },
    float = true,
    pin = true,
    keep_aspect_ratio = true,
    no_initial_focus = true,
    no_follow_mouse = true,
    no_anim = true,
    no_shadow = true,
    no_blur = true,
    no_dim = true,
    border_size = 0,
    rounding = 0,
  })

  -- The island animates itself with springs, and the scrim (behind the
  -- pairing card, the window switcher, the workspace overview, the Features
  -- map and the polkit dialog) and the overlays fade themselves; Hyprland's
  -- layer fade would double up on them when the surfaces first map. The
  -- scrim and Annotate's drawing layer map after the island, which would put
  -- them on top; `order = 1` sorts them ahead of the island in the top
  -- layer's list, which Hyprland draws first, so the island stays above
  -- them. The switcher, the overview, the Features map and the polkit dialog
  -- are in the overlay layer, above both.
  hl.layer_rule({ match = { namespace = "^isla$" }, no_anim = true })
  -- Isla's wallpaper (modules.isla.wallpaper.enable) crossfades itself.
  hl.layer_rule({ match = { namespace = "^isla-wallpaper$" }, no_anim = true })
  hl.layer_rule({ match = { namespace = "^isla-scrim$" }, no_anim = true, order = 1 })
  hl.layer_rule({ match = { namespace = "^isla-annotate$" }, no_anim = true, order = 1 })
  hl.layer_rule({ match = { namespace = "^isla-switcher$" }, no_anim = true })
  hl.layer_rule({ match = { namespace = "^isla-polkit$" }, no_anim = true })
  hl.layer_rule({ match = { namespace = "^isla-overview$" }, no_anim = true })
  hl.layer_rule({ match = { namespace = "^isla-guide$" }, no_anim = true })
  hl.layer_rule({ match = { namespace = "^isla-capture-marks$" }, no_anim = true })

  -- The window switcher, held like Alt+Tab anywhere. Alt+Tab (Shift+Tab
  -- backwards) emits a custom event on Hyprland's event socket, which the
  -- island reads in order: no process per key, so a quick tap never commits
  -- before the switcher armed. A bind cannot see Alt go up after Tab: a
  -- release bind on Alt_L (and Alt_R, for a right Alt held instead) does,
  -- but only a transparent one, since the Tab pressed in between shadows a
  -- plain release bind. It is non-consuming, so the focused app still sees
  -- Alt go up; a plain Alt tap emits nothing, and a commit with no switcher
  -- up does nothing. Esc, Enter and the arrows go to the overlay, which
  -- holds the keyboard while it shows. `qs -c isla ipc call isla-switcher
  -- next` (prev, commit, cancel) does the same from a script.
  hl.unbind("ALT + Tab")
  hl.unbind("ALT + SHIFT + Tab")
  hl.bind("ALT + Tab", hl.dsp.event("isla-switcher next"))
  hl.bind("ALT + SHIFT + Tab", hl.dsp.event("isla-switcher prev"))
  local switcherCommit = { release = true, transparent = true, non_consuming = true }
  hl.bind("ALT + ALT_L", hl.dsp.event("isla-switcher commit"), switcherCommit)
  hl.bind("ALT + SHIFT + ALT_L", hl.dsp.event("isla-switcher commit"), switcherCommit)
  hl.bind("ALT + ALT_R", hl.dsp.event("isla-switcher commit"), switcherCommit)
  hl.bind("ALT + SHIFT + ALT_R", hl.dsp.event("isla-switcher commit"), switcherCommit)

  -- The workspace overview: every workspace of every monitor at once, on
  -- the focused one. Super+Tab stays the host's minimized windows, so it
  -- takes Super+grave (the key above Tab), which the host leaves free. Like
  -- Alt+Tab it emits a custom event the island reads off Hyprland's socket,
  -- so no process starts per press. Esc, Enter and the arrows go to the
  -- overlay while it shows; `qs -c isla ipc call isla-overview toggle` does
  -- the same from a script.
  hl.bind(mainMod .. " + grave", hl.dsp.event("isla-overview toggle"))

  -- Features, every Isla feature with its keys, opened from here (the
  -- Features map, over the dimmed desktop; the Settings app has the same
  -- list). Bound by keycode, so the same physical key fires whichever
  -- layout (us, br) is active: code:61 is the ANSI `/ ?` key (it types `;`
  -- under br), and code:97 the ABNT2 `/ ?` key left of the right Shift,
  -- which an ANSI keyboard lacks. Like Super+grave it emits a custom event
  -- the island reads off Hyprland's socket; `qs -c isla ipc call isla-guide
  -- toggle` does the same from a script. Free on the host.
  hl.bind(mainMod .. " + code:61", hl.dsp.event("isla-guide toggle"))
  hl.bind(mainMod .. " + code:97", hl.dsp.event("isla-guide toggle"))

  -- Isla Files, the island's file manager.
  hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleFiles"))

  -- Capture (isla-capture): Print and Super+Shift+S freeze the screen and
  -- turn the island into Capture's bar with Area armed, so a drag (or a
  -- click, for the whole screen) takes the shot, and the bar offers the
  -- window, the monitor, recording, Annotate, the color picker and text
  -- from a region. Shift for the whole monitor, Alt for the focused window,
  -- at once. Copied and saved to ~/Pictures/Screenshots, with Open, Edit
  -- (Annotate on the shot, saved over it) and Folder. Like Super+grave they
  -- emit a custom event the island reads off Hyprland's socket, so no
  -- process starts per press; `qs -c isla ipc call isla-capture open
  -- screenshot` does the same from a script. While the island is down
  -- (stopped, crashed, restarting) quickshell.service's stop rebinds these
  -- four to isla-shot-fallback (grimblast: area, monitor, window; copied and
  -- saved, no notification) and the island, once up, binds them back as below
  -- (modules/shot-fallback.sh, which must match them). A frozen island
  -- still holds them: Ctrl+Alt+Backspace (docs/freeze.md).
  hl.bind(mainMod .. " + SHIFT + S", hl.dsp.event("isla-capture open screenshot"))
  hl.bind("Print", hl.dsp.event("isla-capture open screenshot"))
  hl.bind("SHIFT + Print", hl.dsp.event("isla-capture shot monitor"))
  hl.bind("ALT + Print", hl.dsp.event("isla-capture shot window"))

  -- Screen tools: pick a color (hyprpicker's zoom lens; the hex is copied,
  -- rgb and hsl in the island's result) and copy the text of a region (the
  -- screenshot's region selection, then tesseract). Free on the host; the
  -- unbind keeps a host bind from firing too.
  hl.unbind(mainMod .. " + SHIFT + P")
  hl.unbind(mainMod .. " + SHIFT + X")
  hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("qs -c isla ipc call isla-picker pick"))
  hl.bind(mainMod .. " + SHIFT + X", hl.dsp.exec_cmd("qs -c isla ipc call isla-ocr grab"))

  -- Annotate the screen: the pill becomes a toolbar to draw over the frozen
  -- monitor, then Copy or Done (copied, and saved to ~/Pictures/Screenshots).
  -- Free on the host; the unbind keeps a host bind from firing too.
  hl.unbind(mainMod .. " + SHIFT + D")
  hl.bind(mainMod .. " + SHIFT + D", hl.dsp.exec_cmd("qs -c isla ipc call isla-annotate toggle"))

  -- The floating camera: opens it where it was left, or closes it.
  -- Super+Alt+C is free on the host.
  hl.bind(mainMod .. " + ALT + C", hl.dsp.exec_cmd("qs -c isla ipc call isla-camera toggle"))

  -- Launcher in the island (Super tap = open or close, two quick taps = Home's
  -- panel, Super+key = normal shortcut; the timing lives in Isla, superTap).
  -- Super is still held when its own release is matched: Hyprland 0.56 wants it
  -- in the bind and 0.57 does not, so the bind ignores modifiers.
  hl.bind("Super_L", hl.dsp.exec_cmd("qs -c isla ipc call isla superTap"), { release = true, ignore_mods = true })

  -- Clipboard history in the launcher, like Windows' Super+V: Enter pastes
  -- into the window that had focus. Takes Super+V from the host, whose
  -- togglefloating moves to Super+Alt+V.
  hl.unbind(mainMod .. " + V")
  hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleClipboard"))

  -- Spotify inside the island.
  hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleSpotify"))

  -- Media keys through Isla, which drives Spotify Connect wherever it plays
  -- (a phone too) and falls back to the MPRIS player; the unbinds keep a
  -- host bind from firing too. locked: they work on the lock screen too.
  hl.unbind("XF86AudioPlay")
  hl.unbind("XF86AudioPause")
  hl.unbind("XF86AudioNext")
  hl.unbind("XF86AudioPrev")
  hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("qs -c isla ipc call isla spotify playPause"), { locked = true })
  hl.bind("XF86AudioPause", hl.dsp.exec_cmd("qs -c isla ipc call isla spotify playPause"), { locked = true })
  hl.bind("XF86AudioNext", hl.dsp.exec_cmd("qs -c isla ipc call isla spotify next"), { locked = true })
  hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("qs -c isla ipc call isla spotify previous"), { locked = true })

  -- Volume and microphone keys through Isla, which shows their OSDs; the
  -- unbinds keep a host bind from firing too. repeating + locked repeats
  -- while held and works on the lock screen, locked only the latter.
  hl.unbind("XF86AudioRaiseVolume")
  hl.unbind("XF86AudioLowerVolume")
  hl.unbind("XF86AudioMute")
  hl.unbind("XF86AudioMicMute")
  hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("qs -c isla ipc call isla volume up"), { repeating = true, locked = true })
  hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("qs -c isla ipc call isla volume down"), { repeating = true, locked = true })
  hl.bind("XF86AudioMute", hl.dsp.exec_cmd("qs -c isla ipc call isla volume mute"), { locked = true })
  hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("qs -c isla ipc call isla mic mute"), { locked = true })

  -- The Control center in the island (quick toggles, Sound).
  hl.unbind(mainMod .. " + C")
  hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleControl"))

  -- Clear the notifications on screen.
  hl.unbind(mainMod .. " + SHIFT + N")
  hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("qs -c isla ipc call isla-notifications clearActive"))

  -- The Settings app in the island.
  hl.unbind(mainMod .. " + SHIFT + comma")
  hl.bind(mainMod .. " + SHIFT + comma", hl.dsp.exec_cmd("qs -c isla ipc call isla-settings toggle"))

  -- Brightness keys through Isla: the focused monitor over DDC/CI, with its
  -- OSD, on monitors without a backlight too. Writes are debounced in Isla.
  hl.unbind("XF86MonBrightnessUp")
  hl.unbind("XF86MonBrightnessDown")
  hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("qs -c isla ipc call isla-display up"), { repeating = true, locked = true })
  hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("qs -c isla ipc call isla-display down"), { repeating = true, locked = true })

  -- Turn off monitors (the Display page's row). Any key or pointer motion
  -- wakes them: Hyprland's default is to stay off until dpms is enabled.
  hl.bind(mainMod .. " + SHIFT + O", hl.dsp.exec_cmd("qs -c isla ipc call isla-display monitorsOff"))
  hl.config({
    misc = {
      key_press_enables_dpms = true,
      mouse_move_enables_dpms = true,
    },
  })

  -- The System card in the island (CPU, GPU, memory, disks, network, top
  -- processes).
  hl.unbind(mainMod .. " + M")
  hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("qs -c isla ipc call isla-system toggle"))

  -- The screen recorder (gpu-screen-recorder, apart from the island): a
  -- region (drag, or click for the whole screen) or the focused monitor, with the
  -- remembered audio (system audio unless a launcher result chose another;
  -- the IPC records any). The same key again stops and saves to
  -- ~/Videos/Isla. Free on the host.
  hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("qs -c isla ipc call isla-recorder toggle region last"))
  hl.bind(mainMod .. " + ALT + R", hl.dsp.exec_cmd("qs -c isla ipc call isla-recorder toggle monitor last"))

  -- The Scratchpad: one plain text note in the island. Free on the host.
  hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("qs -c isla ipc call isla-notes toggle"))

  -- WhatsApp inside the island.
  hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleWhatsApp"))

  -- Slack inside the island.
  hl.bind(mainMod .. " + A", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleSlack"))

  -- Discord inside the island.
  hl.bind(mainMod .. " + G", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleDiscord"))

  -- Telegram inside the island.
  hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleTelegram"))

  -- YouTube Music inside the island.
  hl.bind(mainMod .. " + Y", hl.dsp.exec_cmd("qs -c isla ipc call isla-ytmusic toggle"))

  -- The calendar in the island, and joining the meeting that is starting.
  -- Super+Shift+C is free on the host; the unbind keeps a host bind from
  -- firing too.
  hl.unbind(mainMod .. " + SHIFT + C")
  hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleCalendar"))
  hl.bind(mainMod .. " + ALT + J", hl.dsp.exec_cmd("qs -c isla ipc call isla joinMeeting"))

  -- Mail in the island. Super+Shift+M is free on the host; the unbind keeps
  -- a host bind from firing too.
  hl.unbind(mainMod .. " + SHIFT + M")
  hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleMail"))

  -- The Wallhaven page in the Control center. The last words and filters
  -- stay.
  hl.unbind(mainMod .. " + ALT + W")
  hl.bind(mainMod .. " + ALT + W", hl.dsp.exec_cmd('qs -c isla ipc call isla-wallhaven open ""'))

  -- Home's panel on the focused monitor, as a click on Home opens it; again
  -- closes it. Pin expanded pill stays in Home's quick actions, unbound.
  hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("qs -c isla ipc call isla toggleHome"))

  -- Demo mode for screen recordings: hides messages, names, events and file
  -- names (never saved, off after a restart).
  hl.bind(mainMod .. " + ALT + P", hl.dsp.exec_cmd("qs -c isla ipc call isla demo toggle"))

  -- The glance carousel of the focused monitor. Super+Alt+Left/Right stay the
  -- host's previous/next workspace on the monitor, so stepping between glances
  -- is on Super+Alt+[ and Super+Alt+].
  hl.bind(mainMod .. " + ALT + bracketleft", hl.dsp.exec_cmd("qs -c isla ipc call isla glancePrev"))
  hl.bind(mainMod .. " + ALT + bracketright", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceNext"))
  hl.bind(mainMod .. " + ALT + down", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceOpen"))
  hl.bind(mainMod .. " + ALT + up", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceDismiss"))
  hl.bind(mainMod .. " + ALT + home", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceHome"))
  hl.bind(mainMod .. " + ALT + B", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceDetach"))
  hl.bind(mainMod .. " + ALT + 1", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceJump 1"))
  hl.bind(mainMod .. " + ALT + 2", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceJump 2"))
  hl.bind(mainMod .. " + ALT + 3", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceJump 3"))
  hl.bind(mainMod .. " + ALT + 4", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceJump 4"))
  hl.bind(mainMod .. " + ALT + 5", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceJump 5"))
  hl.bind(mainMod .. " + ALT + 6", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceJump 6"))
  hl.bind(mainMod .. " + ALT + 7", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceJump 7"))
  hl.bind(mainMod .. " + ALT + 8", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceJump 8"))
  hl.bind(mainMod .. " + ALT + 9", hl.dsp.exec_cmd("qs -c isla ipc call isla glanceJump 9"))

  -- The island's interface size (Island settings): a step bigger,
  -- smaller, or back to 100%.
  hl.bind(mainMod .. " + ALT + equal", hl.dsp.exec_cmd("qs -c isla ipc call isla uiScale in"))
  hl.bind(mainMod .. " + ALT + minus", hl.dsp.exec_cmd("qs -c isla ipc call isla uiScale out"))
  hl.bind(mainMod .. " + ALT + 0", hl.dsp.exec_cmd("qs -c isla ipc call isla uiScale reset"))

  -- Emergency restart (docs/freeze.md): kills the island, a core dump in
  -- progress included, and starts it again. Hyprland matches binds before a
  -- key reaches any surface, so it works while a frozen island holds the
  -- keyboard; `dont_inhibit` keeps it through a window's shortcut inhibitor.
  -- Not `locked`: it does nothing while the session is locked, and never
  -- touches the lock.
  hl.unbind("CTRL + ALT + BackSpace")
  hl.bind("CTRL + ALT + BackSpace", hl.dsp.exec_cmd("isla-restart"), { dont_inhibit = true })
end
