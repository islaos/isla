-- isla-greeter's compositor: one Hyprland for the `greeter` user, with nothing in it but the login screen (shell/greeter.qml), which the hook below starts. No binds, no windows, no animations; the keyboard layout is the machine's.
do
  hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

  hl.config({
    input = {
      kb_layout = os.getenv("ISLA_GREETER_KB") or "us",
      kb_variant = os.getenv("ISLA_GREETER_KB_VARIANT") or "",
      follow_mouse = 2,
      touchpad = { natural_scroll = true },
    },
    cursor = { no_warps = true },
    animations = { enabled = false },
    misc = {
      disable_hyprland_logo = true,
      disable_splash_rendering = true,
      background_color = "rgb(000000)",
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
    xwayland = { enabled = false },
  })

  -- The greeter draws its own motion.
  hl.layer_rule({ match = { namespace = "^isla-greeter$" }, no_anim = true })

  -- isla-greeter-run ends this compositor when the greeter is done (the
  -- session started, or the greeter died), which hands the seat to greetd.
  hl.on("hyprland.start", function()
    hl.exec_cmd(os.getenv("ISLA_GREETER_RUN") or "isla-greeter-run")
  end)
end
