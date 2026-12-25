# The graphical installer on the live ISO: nixpkgs' Calamares (kpmcore partitioning) with islaOS' config and branding, offered by the Isla shell at live start and from its Install islaOS button and a launcher entry.
{ config, pkgs, ... }:
let
  calamaresConfig = pkgs.callPackage ./package.nix { calamares = pkgs.calamares-nixos; };

  # Calamares needs root; pkexec drops the session variables, so they are passed back in.
  # `-c` points it at a config dir made here, as the user, before pkexec: the build's config with the
  # branding rendered in Isla's current colors (the shell's snapshot, else colors.json, else dark).
  installIsla = pkgs.writeShellScriptBin "install-islaos" ''
    cfg="''${XDG_RUNTIME_DIR:-/tmp}/islaos-installer"
    rm -rf "$cfg"
    mkdir -p "$cfg"
    ln -s ${calamaresConfig}/etc/calamares/qml "$cfg/qml"
    settings=settings.conf
    islaos-nvidia-check && settings=settings-nvidia.conf
    ln -s ${calamaresConfig}/etc/calamares/$settings "$cfg/settings.conf"
    # Legacy BIOS partitions differently (config/bios/partition.conf).
    modules=modules
    [ -d /sys/firmware/efi ] || modules=modules-bios
    ln -s ${calamaresConfig}/etc/calamares/$modules "$cfg/modules"
    mkdir -p "$cfg/branding"
    snapshot="''${XDG_RUNTIME_DIR:-/tmp}/isla-installer-theme.json"
    colors="''${XDG_CONFIG_HOME:-$HOME/.config}/isla/colors.json"
    args=()
    [ -r "$snapshot" ] && args+=(--tokens "$snapshot")
    [ -r "$colors" ] && args+=(--colors "$colors")
    if ! ${pkgs.python3}/bin/python3 -I ${calamaresConfig}/share/calamares/theme/render.py \
      ${calamaresConfig}/share/calamares/theme/islaos "$cfg/branding/islaos" --root "$cfg" "''${args[@]}"; then
      # The theme must never block an install: fall back to the build's dark branding.
      rm -rf "$cfg/branding"
      ln -s ${calamaresConfig}/etc/calamares/branding "$cfg/branding"
    fi
    # The setuid wrapper: the store's pkexec is not setuid and exits at once.
    exec /run/wrappers/bin/pkexec ${pkgs.coreutils}/bin/env \
      XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
      WAYLAND_DISPLAY="$WAYLAND_DISPLAY" \
      QT_QPA_PLATFORM=wayland \
      XCURSOR_THEME="''${XCURSOR_THEME:-Adwaita}" \
      XCURSOR_SIZE="''${XCURSOR_SIZE:-24}" \
      XCURSOR_PATH="${pkgs.adwaita-icon-theme}/share/icons" \
      ${pkgs.calamares-nixos}/bin/calamares -c "$cfg"
  '';

  entry = pkgs.makeDesktopItem {
    name = "install-islaos";
    desktopName = "Install islaOS";
    genericName = "System Installer";
    comment = "Install islaOS on this computer";
    exec = "install-islaos";
    icon = "${../../../icons/color/scalable/system/isla.svg}";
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

  # The Isla shell shows the live session's welcome (Install or Try) and keeps an Install
  # islaOS button on the desktop while this is set; installed systems never set it.
  home-manager.users.${config.islaos.user}.systemd.user.services.quickshell.Service.Environment = [
    "ISLA_LIVE_INSTALLER=${installIsla}/bin/install-islaos"
  ];

  environment.systemPackages = [
    installIsla
    entry
    pkgs.libnotify
  ];
}
