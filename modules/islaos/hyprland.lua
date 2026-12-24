-- islaOS's base Hyprland session: input, look and the few binds Isla's own (modules/hyprland.lua) does not bring.
do
  -- What islaos.keybinds (modules/islaos/system.nix) changed: keys by action
  -- name, and the browser modules.isla.browser names.
  local nix = islaos_binds or {}
  islaos_binds = nil

  hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

  hl.config({
    input = { kb_layout = "us", kb_variant = "", follow_mouse = 2, touchpad = { natural_scroll = true } },
    cursor = { no_warps = true },
    general = {
      gaps_in = 5,
      gaps_out = 12,
      border_size = 2,
      -- Until Isla's palette writer fills isla-colors.lua (loaded below).
      col = { active_border = "rgba(ffffff40)", inactive_border = "rgba(00000000)" },
      layout = "dwindle",
    },
    decoration = { rounding = 14, rounding_power = 2.6, blur = { enabled = false }, shadow = { enabled = false } },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    -- No welcome screens: the island is the desktop.
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
    ecosystem = { no_update_news = true, no_donation_nag = true },
  })

  -- One action: its name (islaos.keybinds), its default keys, what it runs
  -- and its flags. Read by Nix as text: one `bind("name", { "KEYS" }, ...`
  -- a line.
  local function bind(name, defaults, dispatch, flags)
    for _, key in ipairs((nix.keys or {})[name] or defaults) do
      if flags then
        hl.bind(key, dispatch(), flags)
      else
        hl.bind(key, dispatch())
      end
    end
  end

  local function exec(command)
    return function()
      return hl.dsp.exec_cmd(command)
    end
  end

  local function dsp(call, arg)
    return function()
      return call(arg)
    end
  end

  local mouse = { mouse = true }

  bind("terminal", { "SUPER + Return" }, exec("foot"))
  bind("close", { "SUPER + Q" }, dsp(hl.dsp.window.close))
  bind("browser", { "SUPER + B" }, exec(nix.browser or "firefox"))
  bind("fullscreen", { "SUPER + F" }, dsp(hl.dsp.window.fullscreen, { mode = "maximized" }))
  bind("float", { "SUPER + ALT + V" }, dsp(hl.dsp.window.float, { action = "toggle" }))
  bind("focusLeft", { "SUPER + left" }, dsp(hl.dsp.focus, { direction = "left" }))
  bind("focusRight", { "SUPER + right" }, dsp(hl.dsp.focus, { direction = "right" }))
  bind("focusUp", { "SUPER + up" }, dsp(hl.dsp.focus, { direction = "up" }))
  bind("focusDown", { "SUPER + down" }, dsp(hl.dsp.focus, { direction = "down" }))
  bind("windowDrag", { "SUPER + mouse:272" }, dsp(hl.dsp.window.drag), mouse)
  bind("windowResize", { "SUPER + mouse:273" }, dsp(hl.dsp.window.resize), mouse)

  local function workspace(i)
    return dsp(hl.dsp.focus, { workspace = i })
  end

  local function send(i)
    return dsp(hl.dsp.window.move, { workspace = i })
  end

  bind("workspace1", { "SUPER + 1" }, workspace(1))
  bind("moveToWorkspace1", { "SUPER + SHIFT + 1" }, send(1))
  bind("workspace2", { "SUPER + 2" }, workspace(2))
  bind("moveToWorkspace2", { "SUPER + SHIFT + 2" }, send(2))
  bind("workspace3", { "SUPER + 3" }, workspace(3))
  bind("moveToWorkspace3", { "SUPER + SHIFT + 3" }, send(3))
  bind("workspace4", { "SUPER + 4" }, workspace(4))
  bind("moveToWorkspace4", { "SUPER + SHIFT + 4" }, send(4))
  bind("workspace5", { "SUPER + 5" }, workspace(5))
  bind("moveToWorkspace5", { "SUPER + SHIFT + 5" }, send(5))
  bind("workspace6", { "SUPER + 6" }, workspace(6))
  bind("moveToWorkspace6", { "SUPER + SHIFT + 6" }, send(6))
  bind("workspace7", { "SUPER + 7" }, workspace(7))
  bind("moveToWorkspace7", { "SUPER + SHIFT + 7" }, send(7))
  bind("workspace8", { "SUPER + 8" }, workspace(8))
  bind("moveToWorkspace8", { "SUPER + SHIFT + 8" }, send(8))
  bind("workspace9", { "SUPER + 9" }, workspace(9))
  bind("moveToWorkspace9", { "SUPER + SHIFT + 9" }, send(9))

  -- The plain arrow (Adwaita, the system's XCURSOR_THEME) for Wayland
  -- clients too, instead of Hyprland's own cursor.
  hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor Adwaita 24")
  end)

  -- The live installer (Calamares) is a window on the desktop, not a tile.
  hl.window_rule({ match = { class = "^calamares$" }, float = true, center = true })

  -- Isla's palette writer's border colors, when it has written them.
  local colors = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/isla-colors.lua"
  local f = io.open(colors, "r")
  if f then
    f:close()
    dofile(colors)
  end
end
