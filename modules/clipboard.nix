# The clipboard behind the launcher's clipboard mode: cliphist's watchers as
# user services (every copy goes through isla-clip-store: 200 items, copies
# apps mark as passwords skipped, a copy its app clears again soon after
# dropped, the copy time noted), and wl-clip-persist behind
# `modules.isla.clipboardPersist`, off by default.
#
# Noctalia keeps the clipboard alive after the copying app exits
# (clipboard_keep_from_closed_apps, on by default) and keeps its own
# history: a second keeper would fight it over the selection, so
# wl-clip-persist waits for the Noctalia removal to turn it on. The
# watchers only read the selection through the data control protocol and
# never offer one, so they run beside Noctalia now.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.modules.isla;

  clipStore = pkgs.writeShellApplication {
    name = "isla-clip-store";
    runtimeInputs = [
      pkgs.cliphist
      pkgs.coreutils
      pkgs.gawk
      pkgs.jq
    ];
    text = builtins.readFile ./clip-store.sh;
  };

  # One watcher per kind, as Home Manager's cliphist module runs them: the
  # plain one takes what wl-paste picks (text first), the second the
  # image of a copy that also offers text (a browser's "Copy image").
  # `mode` tells isla-clip-store which one it runs under: only the plain
  # one follows clears (clip-store.sh).
  watcher = description: args: mode: {
    Unit = {
      Description = description;
      PartOf = [ config.wayland.systemd.target ];
      After = [ config.wayland.systemd.target ];
    };
    Service = {
      ExecStart = "${pkgs.wl-clipboard}/bin/wl-paste ${args}--watch ${lib.getExe clipStore} ${mode}";
      Restart = "on-failure";
    };
    Install.WantedBy = [ config.wayland.systemd.target ];
  };
in
{
  options.modules.isla.clipboardPersist = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = ''
      Keep the clipboard after the copying app exits (wl-clip-persist).
      Off while Noctalia does it; the Noctalia removal turns it on.
    '';
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.cliphist ];

    systemd.user.services = {
      isla-clip-history = watcher "Isla clipboard history (cliphist)" "" "text";
      isla-clip-images = watcher "Isla clipboard history, images (cliphist)" "--type image " "image";
    };

    services.wl-clip-persist = lib.mkIf cfg.clipboardPersist {
      enable = true;
      clipboardType = "regular";
    };
  };
}
