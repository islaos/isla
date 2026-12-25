-- The Arch side of Isla's Hyprland config, appended to modules/hyprland.lua by package-files.sh.
-- The palette and wallpaper binds and Super+L are the ones Home Manager turns
-- on there, and the session lock restore is modules/lock/default.nix's.
do
  local mainMod = "SUPER"
  -- Isla's palette colors, written by the palette writer; missing until the first run.
  pcall(dofile, os.getenv("HOME") .. "/.config/hypr/isla-colors.lua")
  -- Light and dark through Isla's palette writer (isla-theme IPC).
  hl.unbind(mainMod .. " + SHIFT + T")
  hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd("qs -c isla ipc call isla-theme toggle"))
  -- The Wallpaper page.
  hl.unbind(mainMod .. " + SHIFT + W")
  hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("qs -c isla ipc call isla-wallpaper open"))
  -- Super+L locks with Isla's lock.
  hl.unbind(mainMod .. " + L")
  hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("isla-lock"))
  -- A lock screen that dies may be taken over by a new one (isla-lock's supervisor).
  hl.config({ misc = { allow_session_lock_restore = true } })
  -- Starts the island and its helpers once Hyprland is up.
  hl.on("hyprland.start", function()
    hl.exec_cmd("isla-session start")
  end)
end
