# The UI checks' environment in CI: Quickshell on the stock QtWebEngine (from the public binary cache, never the patched one) and what the quickshell service gets on a desktop.
{ self, lib }:
system: pkgs:
let
  stable = self.inputs.nixpkgs-isla.legacyPackages.${system};
  own = self.packages.${system};
  motion = stable.callPackage ../packages/isla-motion { };
  quickshell = stable.callPackage ../packages/quickshell-webengine { isla-motion = motion; };
  native = own.isla-native;
  sandbox = own.isla-sandbox.override {
    web-dictionaries = stable.callPackage ../packages/web-dictionaries { };
  };
  fonts = import ./ui-fonts.nix stable;
  nodeFlags = import ./ui-node.nix;
  tools = import ./ui-path.nix { inherit own pkgs quickshell; };
  # GALLIUM_DRIVER keeps Mesa off zink, its first fallback when it cannot open the card: that crashes Quickshell on GitHub's runners, whose vkms is not a PCI device.
  serviceEnv = pkgs.writeText "isla-ci-service-env" ''
    PATH=${lib.makeBinPath tools}
    QML_IMPORT_PATH=${native}/${stable.qt6.qtbase.qtQmlPrefix}
    QT_PLUGIN_PATH=${own.qtimageformats}/${stable.qt6.qtbase.qtPluginPrefix}
    ISLA_EMOJI_TEST=${native.emojiTest}
    ISLA_XKB_RULES=${pkgs.xkeyboard_config}/share/X11/xkb/rules/evdev.lst
    ISLA_WALLPAPER_PLAYER=${lib.getExe own.isla-wallpaper-player}
    ISLA_BWRAP=${lib.getExe pkgs.bubblewrap}
    ISLA_PALETTE_WRITER=1
    FONTCONFIG_FILE=${fonts}
    XCURSOR_PATH=${pkgs.adwaita-icon-theme}/share/icons
    QV4_GC_TIMELIMIT=2
    GALLIUM_DRIVER=llvmpipe
  '';
  app = name: inputs: text: {
    type = "app";
    program = lib.getExe (
      pkgs.writeShellApplication {
        inherit name;
        # `--build` stops here: `nix run` has then built all the check needs.
        text = ''
          [ "''${1-}" != --build ] || exit 0
        ''
        + text;
        runtimeInputs = [
          pkgs.nodejs-slim
          pkgs.git
        ]
        ++ inputs;
      }
    );
    meta.description = "CI's run of the UI checks, see docs/quality/README.md";
  };
in
{
  # The shell's states and flows (tools/ui/ui-check.mjs) on a runner.
  ci-ui-check = app "ci-ui-check" [ sandbox pkgs.hyprland quickshell ] ''
    export ISLA_PLUGIN_BIN=${lib.getExe own.isla-plugin}
    export ISLA_SANDBOX_SERVICE_ENV=${serviceEnv}
    export ISLA_SANDBOX_QUICKSHELL=${lib.getExe quickshell}
    export ISLA_UI_GOLDENS=skip
    root=$(git rev-parse --show-toplevel)
    exec node ${nodeFlags} "$root/tools/ui/ui-check.mjs" --config "$root/shell" "$@"
  '';
  # Every story rendered in nixpkgs' Chromium (tools/ui/storybook-check.mjs).
  ci-storybook-check = app "ci-storybook-check" [ pkgs.agent-browser ] ''
    export AGENT_BROWSER_EXECUTABLE_PATH=${lib.getExe pkgs.chromium}
    export FONTCONFIG_FILE=${fonts}
    export ISLA_STORYBOOK_DIST=${own.storybook}
    root=$(git rev-parse --show-toplevel)
    exec node ${nodeFlags} "$root/tools/ui/storybook-check.mjs" "$@"
  '';
}
