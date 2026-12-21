# The graphical installer on the live ISO: nixpkgs' Calamares (kpmcore partitioning) with islaOS' config and branding, offered at live start and from an "Install islaOS" launcher entry.
{ config, pkgs, ... }:
let
  calamaresConfig = pkgs.callPackage ./package.nix { calamares = pkgs.calamares-nixos; };

  # Calamares needs root; pkexec drops the session variables, so they are passed back in.
  # `-c` points it at islaOS' config, ahead of the nixos extensions the nixpkgs wrapper adds.
  installIsla = pkgs.writeShellScriptBin "install-islaos" ''
    if [ ! -d /sys/firmware/efi ]; then
      ${pkgs.libnotify}/bin/notify-send -u critical "islaOS" "This computer did not start in UEFI mode. islaOS installs on UEFI machines only."
      exit 1
    fi
    # The setuid wrapper: the store's pkexec is not setuid and exits at once.
    exec /run/wrappers/bin/pkexec ${pkgs.coreutils}/bin/env \
      XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
      WAYLAND_DISPLAY="$WAYLAND_DISPLAY" \
      QT_QPA_PLATFORM=wayland \
      ${pkgs.calamares-nixos}/bin/calamares -c ${calamaresConfig}/etc/calamares
  '';

  # The live session's first question: install now, or try islaOS and install later from the launcher.
  welcome = pkgs.writeShellScriptBin "islaos-welcome" ''
    if ${pkgs.zenity}/bin/zenity --question --title "Welcome to islaOS" \
      --text "Install islaOS on this computer, or try it first without changing anything. You can install later from the launcher (Install islaOS)." \
      --ok-label "Install islaOS" --cancel-label "Try islaOS" --width 420; then
      exec ${installIsla}/bin/install-islaos
    fi
  '';

  entry = pkgs.makeDesktopItem {
    name = "install-islaos";
    desktopName = "Install islaOS";
    genericName = "System Installer";
    comment = "Install islaOS on this computer";
    exec = "install-islaos";
    icon = "${../../../icons/color/scalable/isla.svg}";
    categories = [ "System" ];
    keywords = [
      "install"
      "installer"
      "islaOS"
    ];
  };
in
{
  # Calamares runs as root through pkexec, and kpmcore reaches the disks through polkit.
  security.polkit.enablePkexecWrapper = true;
  programs.partition-manager.enable = true;
  # The live user is a wheel member and may do anything through polkit, as on nixpkgs' graphical ISOs.
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });
  '';

  # The live session asks Try or Install as it starts; Try leaves the live desktop.
  home-manager.users.${config.islaos.user}.wayland.windowManager.hyprland.extraConfig = ''
    hl.on("hyprland.start", function()
      hl.exec_cmd("${welcome}/bin/islaos-welcome")
    end)
  '';

  environment.systemPackages = [
    installIsla
    entry
    pkgs.libnotify
  ];
}
