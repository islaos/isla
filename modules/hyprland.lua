-- Isla's Hyprland binds, window rules and layer rules, appended by modules/home.nix.
do
  -- What Home Manager configured (modules/options/keybinds.nix): `keys` per
  -- action name in place of the defaults below, and the binds of the parts
  -- turned on (`palette`, `wallpaper`, `lock` with its command). Nil
  -- elsewhere (the Arch package): the defaults.
  local nix = isla_binds or {}
  isla_binds = nil

  local function exec(command)
    return function()
      return hl.dsp.exec_cmd(command)
    end
  end

  local function call(args)
    return exec("qs -c isla ipc call " .. args)
  end

  local function event(name)
    return function()
      return hl.dsp.event(name)
    end
  end

  -- One action: its name (modules.isla.keybinds), its default keys, what it
  -- runs and its flags. `unbind` first frees the key of a host bind. Read by
  -- Nix and tools/guide as text: one `bind("name", { "KEYS" }, ...` a line.
  local function bind(name, defaults, dispatch, flags, unbind)
    return { keys = (nix.keys or {})[name] or defaults, dispatch = dispatch, flags = flags, unbind = unbind }
  end

  -- Binds a group of actions, every unbind of it first. A key Isla bound
  -- already is never unbound again, so moving an action onto another's
  -- default key keeps both binds.
  local taken = {}
  local function binds(...)
    local group = { ... }
    for _, b in ipairs(group) do
      for _, key in ipairs(b.keys) do
        if b.unbind and not taken[key] then
          hl.unbind(key)
        end
      end
    end
    for _, b in ipairs(group) do
      for _, key in ipairs(b.keys) do
        taken[key] = true
        local flags = b.flags
        if type(flags) == "function" then
          flags = flags(key)
        end
        if flags then
          hl.bind(key, b.dispatch(), flags)
        else
          hl.bind(key, b.dispatch())
        end
      end
    end
  end

  local locked = { locked = true }
  local held = { repeating = true, locked = true }
  -- A tap of a modifier alone fires on its release. Super is still held when
  -- its own release is matched: Hyprland 0.56 wants it in the bind and 0.57
  -- does not, so the bind ignores modifiers.
  local function tap(key)
    local last = key:match("[^+%s]+$") or ""
    if last:match("_[LR]$") then
      return { release = true, ignore_mods = true }
    end
  end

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
  -- next` (prev, commit, cancel) does the same from a script. The commit
  -- binds follow the modifier of the configured keys, which must be one of
  -- Alt, Super or Ctrl (modules/options/keybinds.nix checks it).
  local next_ = bind("switcherNext", { "ALT + Tab" }, event("isla-switcher next"), nil, true)
  local prev_ = bind("switcherPrev", { "ALT + SHIFT + Tab" }, event("isla-switcher prev"), nil, true)
  binds(next_, prev_)
  local switcherCommit = { release = true, transparent = true, non_consuming = true }
  local releases = { ALT = "ALT", SUPER = "SUPER", CTRL = "Control" }
  local done = {}
  for _, b in ipairs({ next_, prev_ }) do
    for _, key in ipairs(b.keys) do
      for mod in key:gmatch("[^+%s]+") do
        local keysym = releases[mod]
        if keysym and not done[mod] then
          done[mod] = true
          for _, side in ipairs({ "_L", "_R" }) do
            hl.bind(mod .. " + " .. keysym .. side, hl.dsp.event("isla-switcher commit"), switcherCommit)
            hl.bind(mod .. " + SHIFT + " .. keysym .. side, hl.dsp.event("isla-switcher commit"), switcherCommit)
          end
        end
      end
    end
  end

  -- The workspace overview: every workspace of every monitor at once, on
  -- the focused one. Super+Tab stays the host's minimized windows, so it
  -- takes Super+grave (the key above Tab), which the host leaves free. Like
  -- Alt+Tab it emits a custom event the island reads off Hyprland's socket,
  -- so no process starts per press. Esc, Enter and the arrows go to the
  -- overlay while it shows; `qs -c isla ipc call isla-overview toggle` does
  -- the same from a script.
  binds(bind("overview", { "SUPER + grave" }, event("isla-overview toggle")))

  -- Features, every Isla feature with its keys, opened from here (the
  -- Features map, over the dimmed desktop; the Settings app has the same
  -- list). Bound by keycode, so the same physical key fires whichever
  -- layout (us, br) is active: code:61 is the ANSI `/ ?` key (it types `;`
  -- under br), and code:97 the ABNT2 `/ ?` key left of the right Shift,
  -- which an ANSI keyboard lacks. Like Super+grave it emits a custom event
  -- the island reads off Hyprland's socket; `qs -c isla ipc call isla-guide
  -- toggle` does the same from a script. Free on the host.
  binds(
    bind("features", { "SUPER + code:61", "SUPER + code:97" }, event("isla-guide toggle"))
  )

  -- Isla Files, the island's file manager.
  binds(bind("files", { "SUPER + E" }, call("isla toggleFiles")))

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
  binds(
    bind("capture", { "SUPER + SHIFT + S", "Print" }, event("isla-capture open screenshot")),
    bind("screenshotMonitor", { "SHIFT + Print" }, event("isla-capture shot monitor")),
    bind("screenshotWindow", { "ALT + Print" }, event("isla-capture shot window"))
  )

  -- Screen tools: pick a color (hyprpicker's zoom lens; the hex is copied,
  -- rgb and hsl in the island's result) and copy the text of a region (the
  -- screenshot's region selection, then tesseract). Free on the host; the
  -- unbind keeps a host bind from firing too.
  binds(
    bind("pickColor", { "SUPER + SHIFT + P" }, call("isla-picker pick"), nil, true),
    bind("textFromRegion", { "SUPER + SHIFT + X" }, call("isla-ocr grab"), nil, true)
  )

  -- Annotate the screen: the pill becomes a toolbar to draw over the frozen
  -- monitor, then Copy or Done (copied, and saved to ~/Pictures/Screenshots).
  -- Free on the host; the unbind keeps a host bind from firing too.
  binds(bind("annotate", { "SUPER + SHIFT + D" }, call("isla-annotate toggle"), nil, true))

  -- The floating camera: opens it where it was left, or closes it.
  -- Super+Alt+C is free on the host.
  binds(bind("camera", { "SUPER + ALT + C" }, call("isla-camera toggle")))

  -- Launcher in the island (Super tap = open or close, two quick taps = Home's
  -- panel, Super+key = normal shortcut; the timing lives in Isla, superTap).
  binds(bind("launcher", { "Super_L" }, call("isla superTap"), tap))

  -- Clipboard history in the launcher, like Windows' Super+V: Enter pastes
  -- into the window that had focus. Takes Super+V from the host, whose
  -- togglefloating moves to Super+Alt+V.
  binds(bind("clipboard", { "SUPER + V" }, call("isla toggleClipboard"), nil, true))

  -- Spotify inside the island.
  binds(bind("spotify", { "SUPER + S" }, call("isla toggleSpotify")))

  -- Media keys through Isla, which drives Spotify Connect wherever it plays
  -- (a phone too) and falls back to the MPRIS player; the unbinds keep a
  -- host bind from firing too. locked: they work on the lock screen too.
  binds(
    bind("mediaPlay", { "XF86AudioPlay" }, call("isla spotify playPause"), locked, true),
    bind("mediaPause", { "XF86AudioPause" }, call("isla spotify playPause"), locked, true),
    bind("mediaNext", { "XF86AudioNext" }, call("isla spotify next"), locked, true),
    bind("mediaPrevious", { "XF86AudioPrev" }, call("isla spotify previous"), locked, true)
  )

  -- Volume and microphone keys through Isla, which shows their OSDs; the
  -- unbinds keep a host bind from firing too. repeating + locked repeats
  -- while held and works on the lock screen, locked only the latter.
  binds(
    bind("volumeUp", { "XF86AudioRaiseVolume" }, call("isla volume up"), held, true),
    bind("volumeDown", { "XF86AudioLowerVolume" }, call("isla volume down"), held, true),
    bind("volumeMute", { "XF86AudioMute" }, call("isla volume mute"), locked, true),
    bind("micMute", { "XF86AudioMicMute" }, call("isla mic mute"), locked, true)
  )

  -- The Control center in the island (quick toggles, Sound).
  binds(bind("control", { "SUPER + C" }, call("isla toggleControl"), nil, true))

  -- Clear the notifications on screen.
  binds(bind("clearNotifications", { "SUPER + SHIFT + N" }, call("isla-notifications clearActive"), nil, true))

  -- The Settings app in the island.
  binds(bind("settings", { "SUPER + SHIFT + comma" }, call("isla-settings toggle"), nil, true))

  -- Brightness keys through Isla: the focused monitor over DDC/CI, with its
  -- OSD, on monitors without a backlight too. Writes are debounced in Isla.
  binds(
    bind("brightnessUp", { "XF86MonBrightnessUp" }, call("isla-display up"), held, true),
    bind("brightnessDown", { "XF86MonBrightnessDown" }, call("isla-display down"), held, true)
  )

  -- Turn off monitors (the Display page's row). Any key or pointer motion
  -- wakes them: Hyprland's default is to stay off until dpms is enabled.
  binds(bind("monitorsOff", { "SUPER + SHIFT + O" }, call("isla-display monitorsOff")))
  hl.config({
    misc = {
      key_press_enables_dpms = true,
      mouse_move_enables_dpms = true,
    },
  })

  -- The System card in the island (CPU, GPU, memory, disks, network, top
  -- processes).
  binds(bind("system", { "SUPER + M" }, call("isla-system toggle"), nil, true))

  -- The screen recorder (gpu-screen-recorder, apart from the island): a
  -- region (drag, or click for the whole screen) or the focused monitor, with the
  -- remembered audio (system audio unless a launcher result chose another;
  -- the IPC records any). The same key again stops and saves to
  -- ~/Videos/Isla. Free on the host.
  binds(
    bind("recordRegion", { "SUPER + SHIFT + R" }, call("isla-recorder toggle region last")),
    bind("recordMonitor", { "SUPER + ALT + R" }, call("isla-recorder toggle monitor last"))
  )

  -- The Scratchpad: one plain text note in the island. Free on the host.
  binds(bind("scratchpad", { "SUPER + N" }, call("isla-notes toggle")))

  -- WhatsApp inside the island.
  binds(bind("whatsapp", { "SUPER + W" }, call("isla toggleWhatsApp")))

  -- Slack inside the island.
  binds(bind("slack", { "SUPER + A" }, call("isla toggleSlack")))

  -- Discord inside the island.
  binds(bind("discord", { "SUPER + G" }, call("isla toggleDiscord")))

  -- Telegram inside the island.
  binds(bind("telegram", { "SUPER + T" }, call("isla toggleTelegram")))

  -- YouTube Music inside the island.
  binds(bind("ytmusic", { "SUPER + Y" }, call("isla-ytmusic toggle")))

  -- The calendar in the island, and joining the meeting that is starting.
  -- Super+Shift+C is free on the host; the unbind keeps a host bind from
  -- firing too.
  binds(
    bind("calendar", { "SUPER + SHIFT + C" }, call("isla toggleCalendar"), nil, true),
    bind("joinMeeting", { "SUPER + ALT + J" }, call("isla joinMeeting"))
  )

  -- Mail in the island. Super+Shift+M is free on the host; the unbind keeps
  -- a host bind from firing too.
  binds(bind("mail", { "SUPER + SHIFT + M" }, call("isla toggleMail"), nil, true))

  -- The Wallhaven page in the Control center. The last words and filters
  -- stay.
  binds(bind("wallhaven", { "SUPER + ALT + W" }, call('isla-wallhaven open ""'), nil, true))

  -- Home's panel on the focused monitor, as a click on Home opens it; again
  -- closes it. Pin expanded pill stays in Home's quick actions, unbound.
  binds(bind("panel", { "SUPER + I" }, call("isla toggleHome")))

  -- Demo mode for screen recordings: hides messages, names, events and file
  -- names (never saved, off after a restart).
  binds(bind("demo", { "SUPER + ALT + P" }, call("isla demo toggle")))

  -- The glance carousel of the focused monitor. Super+Alt+Left/Right stay the
  -- host's previous/next workspace on the monitor, so stepping between glances
  -- is on Super+Alt+[ and Super+Alt+].
  binds(
    bind("glancePrev", { "SUPER + ALT + bracketleft" }, call("isla glancePrev")),
    bind("glanceNext", { "SUPER + ALT + bracketright" }, call("isla glanceNext")),
    bind("glanceOpen", { "SUPER + ALT + down" }, call("isla glanceOpen")),
    bind("glanceDismiss", { "SUPER + ALT + up" }, call("isla glanceDismiss")),
    bind("glanceHome", { "SUPER + ALT + home" }, call("isla glanceHome")),
    bind("glanceDetach", { "SUPER + ALT + B" }, call("isla glanceDetach")),
    bind("glanceJump1", { "SUPER + ALT + 1" }, call("isla glanceJump 1")),
    bind("glanceJump2", { "SUPER + ALT + 2" }, call("isla glanceJump 2")),
    bind("glanceJump3", { "SUPER + ALT + 3" }, call("isla glanceJump 3")),
    bind("glanceJump4", { "SUPER + ALT + 4" }, call("isla glanceJump 4")),
    bind("glanceJump5", { "SUPER + ALT + 5" }, call("isla glanceJump 5")),
    bind("glanceJump6", { "SUPER + ALT + 6" }, call("isla glanceJump 6")),
    bind("glanceJump7", { "SUPER + ALT + 7" }, call("isla glanceJump 7")),
    bind("glanceJump8", { "SUPER + ALT + 8" }, call("isla glanceJump 8")),
    bind("glanceJump9", { "SUPER + ALT + 9" }, call("isla glanceJump 9"))
  )

  -- The island's interface size (Island settings): a step bigger,
  -- smaller, or back to 100%.
  binds(
    bind("uiScaleIn", { "SUPER + ALT + equal" }, call("isla uiScale in")),
    bind("uiScaleOut", { "SUPER + ALT + minus" }, call("isla uiScale out")),
    bind("uiScaleReset", { "SUPER + ALT + 0" }, call("isla uiScale reset"))
  )

  -- Emergency restart (docs/freeze.md): kills the island, a core dump in
  -- progress included, and starts it again. Hyprland matches binds before a
  -- key reaches any surface, so it works while a frozen island holds the
  -- keyboard; `dont_inhibit` keeps it through a window's shortcut inhibitor.
  -- Not `locked`: it does nothing while the session is locked, and never
  -- touches the lock.
  binds(bind("restart", { "CTRL + ALT + BackSpace" }, exec("isla-restart"), { dont_inhibit = true }, true))

  -- The parts Home Manager turns on (and their keys with them).
  if nix.palette then
    -- Light and dark through Isla's palette writer (isla-theme IPC).
    binds(bind("theme", { "SUPER + SHIFT + T" }, call("isla-theme toggle"), nil, true))
  end
  if nix.wallpaper then
    -- The Wallpaper page.
    binds(bind("wallpaper", { "SUPER + SHIFT + W" }, call("isla-wallpaper open"), nil, true))
  end
  if nix.lock then
    -- Isla's lock.
    binds(bind("lock", { "SUPER + L" }, exec(nix.lock), nil, true))
  end
end
