# Isla's packages for one system: apps' runtimes, the Qt scope, islaOS images and the quality gates.
{
  self,
  lib,
  islaQt,
  islaos,
}:
system: pkgs:
let
  isla = islaQt system;
in
{
  isla-files = pkgs.callPackage ../packages/isla-files { };
  # Google Calendar through GNOME Online Accounts, for shell/apps/calendar.
  isla-calendar = pkgs.callPackage ../packages/isla-calendar { };
  # Gmail over IMAP and SMTP through GNOME Online Accounts, for
  # shell/apps/mail.
  isla-mail = pkgs.callPackage ../packages/isla-mail { };
  # Plugins: the CLI and the guard their helpers run under, docs/plugins.
  isla-plugin = pkgs.callPackage ../packages/isla-plugin { };
  # How the island opens an app: its open window, or a new one.
  isla-launch = pkgs.callPackage ../packages/isla-launch { };
  # The browser extension that tells the island which tabs play, and the
  # host the browser runs for it (modules/nixos.nix, browserTabs).
  isla-tabs = pkgs.callPackage ../packages/isla-tabs { };
  # The BlueZ pairing agent and the System glance's sampler, for
  # shell/services/core/IslaSystem.qml.
  isla-system = pkgs.callPackage ../packages/isla-system { };
  # The idle daemon (isla-idle.service): Lock after, Turn off monitors after,
  # lock before sleep and the idle inhibitors, in place of hypridle.
  isla-idle = pkgs.callPackage ../packages/isla-idle { };
  # Isla's C++ QML modules outside Quickshell's build (Isla.Graph):
  # on nixpkgs-isla's stock Qt, away from the patched scope's rebuilds.
  isla-native = isla.pkgs.callPackage ../packages/isla-native { };
  # The video wallpaper's sandboxed decoder (libmpv, EGL), on
  # nixpkgs-isla's mpv; `.headless` is its test client and flood
  # player, `.flood` the same with the frame flood as main program.
  isla-wallpaper-player = isla.pkgs.callPackage ../packages/isla-wallpaper-player { };
  # WebP and other image plugins for the wallpaper layer: the stock
  # Qt's, on the very qtbase Isla's scope runs (binary cache only).
  qtimageformats = isla.pkgs.qt6.qtimageformats;
  # The web views' Qt (packages/qtwebengine-vsync): the patched
  # QtWebEngine, the Quickshell that loads it with Isla's native QML
  # types (packages/isla-motion) and the dictionaries it converts.
  # All of them come from nixpkgs-isla, never from the consumer's
  # nixpkgs.
  qtwebengine = isla.qt6.qtwebengine;
  inherit (isla) isla-motion;
  quickshell-webengine = isla.pkgs.callPackage ../packages/quickshell-webengine {
    inherit (isla) qt6 quickshell isla-motion;
  };
  web-dictionaries = isla.pkgs.callPackage ../packages/web-dictionaries { inherit (isla) qt6; };
  isla-sandbox = pkgs.callPackage ../sandbox {
    inherit (self.packages.${system}) isla-native web-dictionaries;
  };
  # The landing page as deployed, see site/README.md.
  site = pkgs.callPackage ../packages/isla-site { };
  # Isla's component reference as static files, see storybook/README.md.
  storybook = pkgs.callPackage ../packages/isla-storybook { };
  # islaOS, the bootable ISO (docs/islaos/islaos.md).
  islaos-iso = islaos.islaosIso;
  islaos-vm = islaos.islaosVm;

  # The full checker, see scripts/quality and AGENTS.md, "Code quality".
  quality = import ../scripts/quality {
    inherit pkgs;
    configFile = ../.quality.toml;
    # What qmllint resolves imports against. Plain quickshell: the
    # webengine patch only touches startup, not the QML types, and
    # the plain build comes from the binary cache instead of CI.
    # Isla.Motion is built on the same Qt: qmllint reads its qmltypes.
    qmlImportPaths = map (pkg: "${pkg}/${pkgs.qt6.qtbase.qtQmlPrefix}") [
      pkgs.qt6.qtdeclarative
      pkgs.quickshell
      (pkgs.callPackage ../packages/isla-motion { })
      (pkgs.callPackage ../packages/isla-native { })
      pkgs.qt6.qtwebengine
      pkgs.qt6.qtmultimedia
    ];
    # One clippy report per crate in .quality.toml's rust_crates.
    clippyReports = lib.listToAttrs (
      map
        (crate: {
          name = "packages/${crate}";
          value = pkgs.callPackage ../scripts/quality/clippy.nix {
            package = self.packages.${system}.${crate};
            confDir = lib.fileset.toSource {
              root = ../packages + "/${crate}";
              fileset = ../packages + "/${crate}/clippy.toml";
            };
          };
        })
        [
          "isla-files"
          "isla-calendar"
          "isla-mail"
          "isla-system"
          "isla-idle"
        ]
    );
  };
}
