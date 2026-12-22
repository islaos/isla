# Isla's `nix run` apps for one system: sandbox, quality, i18n-update, ui-check,
# storybook-check.
{ self, lib }:
system: pkgs:
let
  qualityLite = import ../scripts/quality {
    inherit pkgs;
    configFile = ../.quality.toml;
  };
  nodeFlags = import ./ui-node.nix;
in
import ./ui-env.nix { inherit self lib; } system pkgs
// {
  # `nix run .#isla-sandbox -- start ./shell`, see docs/sandbox.md.
  isla-sandbox = {
    type = "app";
    program = lib.getExe self.packages.${system}.isla-sandbox;
    meta.description = "Run an Isla config in a headless Hyprland of its own";
  };
  # `nix run .#quality [-- --update-baseline | --write-index]`.
  quality = {
    type = "app";
    program = lib.getExe self.packages.${system}.quality;
    meta.description = "Run Isla's quality gates against the baseline";
  };
  # `nix run .#i18n-update`: refreshes the catalogs from the sources, docs/i18n/README.md.
  i18n-update = {
    type = "app";
    program = "${pkgs.writeShellScript "i18n-update" ''
      export LUPDATE=${lib.getExe' pkgs.qt6.qttools "lupdate"}
      cd "$(${lib.getExe pkgs.git} rev-parse --show-toplevel)"
      exec ${lib.getExe pkgs.bash} tools/i18n/lupdate.sh packages/isla-native/i18n/catalogs
    ''}";
    meta.description = "Refresh the translation catalogs from the shell's sources";
  };
  # `nix run .#islaos-vm`: islaOS in a QEMU VM, docs/islaos/islaos.md.
  islaos-vm = {
    type = "app";
    program = lib.getExe self.packages.${system}.islaos-vm;
    meta.description = "Run islaOS (Hyprland with Isla) as a QEMU VM";
  };
  # `nix run .#ui-check [-- --update]`: the shell's states and flows in a
  # sandbox against goldens and the mock, see tools/ui/README.md. Needs
  # agent-browser on PATH only for storybook-check.
  ui-check = {
    type = "app";
    program = "${pkgs.writeShellScript "ui-check" ''
      export PATH=${
        lib.makeBinPath [
          pkgs.nodejs-slim
          self.packages.${system}.isla-sandbox
        ]
      }:$PATH
      export ISLA_PLUGIN_BIN=${lib.getExe self.packages.${system}.isla-plugin}
      export ISLA_FILES_BIN=${lib.getExe self.packages.${system}.isla-files}
      export ISLA_I18N_QML=${
        pkgs.linkFarm "isla-i18n-qml" {
          "Isla/I18n" = "${self.packages.${system}.isla-native}/lib/qt-6/qml/Isla/I18n";
        }
      }
      root=$(${lib.getExe pkgs.git} rev-parse --show-toplevel)
      exec node ${nodeFlags} "$root/tools/ui/ui-check.mjs" --config "$root/shell" "$@"
    ''}";
    meta.description = "Drive the shell in a sandbox and diff it against goldens and the mock";
  };
  # `nix run .#storybook-check [-- --update]`: renders every story with
  # agent-browser and diffs the key ones against goldens.
  storybook-check = {
    type = "app";
    program = "${pkgs.writeShellScript "storybook-check" ''
      export PATH=${lib.makeBinPath [ pkgs.nodejs-slim ]}:$PATH
      export ISLA_STORYBOOK_DIST=''${ISLA_STORYBOOK_DIST:-${self.packages.${system}.storybook}}
      root=$(${lib.getExe pkgs.git} rev-parse --show-toplevel)
      exec node ${nodeFlags} "$root/tools/ui/storybook-check.mjs" "$@"
    ''}";
    meta.description = "Render every Storybook story and diff the key ones against goldens";
  };
  # The gates without qmllint and clippy, which need the shell's Qt
  # and the crates built.
  quality-fast = {
    type = "app";
    program = "${pkgs.writeShellScript "quality-fast" ''
      exec ${lib.getExe qualityLite} --fast "$@"
    ''}";
    meta.description = "Run Isla's fast quality gates (no qmllint, no clippy)";
  };
}
