# Isla's apps for the rest of the desktop: their desktop entries, the link and file types they take, and Isla Files as folder handler and file chooser. An app turned off has none of them.
{
  cfg,
  lib,
  pkgs,
  appOn,
  islaOpen,
  islaFiles,
  viewerTypes,
}:
let
  exec = args: "${lib.getExe islaOpen} ${args}";

  apps = import ./options/desktop-apps.nix;
  enabled = lib.filterAttrs (id: _: appOn id) apps;

  entry =
    id: app:
    lib.nameValuePair "isla-${id}" (
      {
        inherit (app) name genericName;
        exec = exec "${id} %u";
        icon = app.icon or id;
        categories =
          app.categories or [
            "Network"
            "InstantMessaging"
          ];
      }
      // lib.optionalAttrs (app ? scheme) { mimeType = [ "x-scheme-handler/${app.scheme}" ]; }
    );
in
{
  # The island's apps for the rest of the desktop: other launchers list them,
  # and their links open in the island (isla-open). The island's own launcher
  # skips isla-* entries, it lists these apps already. isla-viewer (hidden)
  # opens pictures and videos in Isla Viewer, from Isla Files and any app's
  # xdg-open.
  desktopEntries = lib.mapAttrs' entry enabled // {
    # The default web browser (modules.isla.browser), but for the links above.
    isla-browser = {
      name = "${cfg.browser.name} (Isla links)";
      exec = exec "browser %U";
      icon = cfg.browser.icon;
      noDisplay = true;
      mimeType = [
        "x-scheme-handler/http"
        "x-scheme-handler/https"
      ];
    };
    isla-viewer = {
      name = "Isla Viewer";
      exec = exec "viewer %f";
      icon = "image-x-generic";
      noDisplay = true;
      mimeType = viewerTypes;
    };
  };

  # Ahead of the apps the island replaces, and of Chrome for web links,
  # which isla-browser falls back to. Folders (xdg-open, Chrome's Downloads)
  # open in Isla Files, whose entry comes with its package (the portal
  # below). Pictures and videos open in Isla Viewer, before a host's own
  # default for the same type (mkBefore and lists, as for http, so the two
  # merge instead of clashing).
  mimeApps.defaultApplications =
    lib.mapAttrs' (id: app: lib.nameValuePair "x-scheme-handler/${app.scheme}" "isla-${id}.desktop") (
      lib.filterAttrs (_: app: app ? scheme) enabled
    )
    // {
      "x-scheme-handler/http" = lib.mkBefore [ "isla-browser.desktop" ];
      "x-scheme-handler/https" = lib.mkBefore [ "isla-browser.desktop" ];
    }
    // lib.optionalAttrs (appOn "files") {
      "inode/directory" = "isla-files.desktop";
      "x-directory/normal" = "isla-files.desktop";
    }
    // lib.genAttrs viewerTypes (_: lib.mkBefore [ "isla-viewer.desktop" ]);

  # Isla Files is the file manager and every app's file dialog. Its core
  # owns org.freedesktop.FileManager1 ("Show in folder") and the portal
  # FileChooser backend `isla` while the island runs; the package's D-Bus
  # activation files wake the island when either is called first. The rest
  # of the portal interfaces stay with Hyprland's and GTK's, and without
  # Isla Files the file dialogs are GTK's too. x-d-p reads portals and this
  # file at start: changes need a relogin (or `systemctl --user restart
  # xdg-desktop-portal`).
  portal = {
    extraPortals = [ (if appOn "files" then islaFiles else pkgs.xdg-desktop-portal-gtk) ];
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [ (if appOn "files" then "isla" else "gtk") ];
    };
  };
}
