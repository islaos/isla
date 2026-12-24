-- islaOS's base Hyprland session: input, look and the few binds Isla's own (modules/hyprland.lua) does not bring.
do
  local mainMod = "SUPER"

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

  hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd("foot"))
  hl.bind(mainMod .. " + Q", hl.dsp.window.close())
  hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("firefox"))
  hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
  hl.bind(mainMod .. " + ALT + V", hl.dsp.window.float({ action = "toggle" }))
  hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
  hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
  hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
  hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))
  hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
  hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

  for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
  end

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
