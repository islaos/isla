# Isla's quick checks for one system: the pre-commit hook and the tests of scripts, tools and shell data.
{
  self,
  lib,
  git-hooks,
}:
system: pkgs: {
  pre-commit = git-hooks.lib.${system}.run {
    src = ../.;
    hooks = {
      nixfmt.enable = true;
      # statix, deadnix, shellcheck and rustfmt run inside the
      # checker, which ratchets their findings against the baseline.
      quality = {
        enable = true;
        name = "quality";
        entry = "${
          lib.getExe (
            import ../scripts/quality {
              inherit pkgs;
              configFile = ../.quality.toml;
            }
          )
        } --fast";
        pass_filenames = false;
        always_run = true;
      };
    };
  };
  # Proves the landing page still bundles, and the Storybook still
  # builds on the shell's theme code.
  inherit (self.packages.${system}) site storybook;
  # The quality checker's own tests (scripts/quality/tests): the
  # ratchet, the block extractors and the rules, on throwaway repos.
  quality-tests =
    pkgs.runCommand "isla-quality-tests"
      {
        nativeBuildInputs = [
          (pkgs.python3.withPackages (ps: [ ps.lizard ]))
          pkgs.tokei
          pkgs.git
        ];
      }
      ''
        cp -r ${../scripts/quality} quality
        chmod -R u+w quality
        cd quality
        HOME=$TMPDIR python3 -B -m unittest discover -s tests -t . >$out 2>&1 || { cat $out; exit 1; }
        cat $out
      '';
  # isla-plugin's manifest, store, install and limiter rules. The tests
  # read docs/plugins/plugin.schema.json at its place in the repo.
  plugin-tests =
    pkgs.runCommand "isla-plugin-tests"
      {
        # git: the test that installs from a repository.
        nativeBuildInputs = [
          pkgs.python3
          pkgs.gitMinimal
        ];
        # test_launch runs the packaged command.
        ISLA_PLUGIN_BIN = pkgs.lib.getExe (pkgs.callPackage ../packages/isla-plugin { });
      }
      ''
        mkdir -p repo/packages repo/docs
        cp -r ${../packages/isla-plugin} repo/packages/isla-plugin
        cp -r ${../docs/plugins} repo/docs/plugins
        cp -r ${../examples} repo/examples
        cd repo/packages/isla-plugin
        python3 -B -m unittest discover -s tests -t . >$out 2>&1 || { cat $out; exit 1; }
        cat $out
      '';
  # isla-launch, the packaged command, with a fake hyprctl and systemd-run.
  launch-tests =
    pkgs.runCommand "isla-launch-tests"
      {
        nativeBuildInputs = [ pkgs.python3 ];
        ISLA_LAUNCH_BIN = pkgs.lib.getExe (pkgs.callPackage ../packages/isla-launch { });
      }
      ''
        python3 -B -m unittest discover -s ${../packages/isla-launch/tests} >$out 2>&1 || { cat $out; exit 1; }
        cat $out
      '';
  # The islaOS installer's answers, as the job writes them into local.nix.
  installer-tests =
    pkgs.runCommand "islaos-installer-tests" { nativeBuildInputs = [ pkgs.python3 ]; }
      ''
        cp -r ${../modules/islaos/calamares} calamares
        cd calamares
        export ISLAOS_NVIDIA_CHECK=${../modules/islaos/nvidia/check.sh}
        python3 -B -m unittest discover -s tests >$out 2>&1 || { cat $out; exit 1; }
        cat $out
      '';
  # tools/ui's PNG codec and image diff (the UI checks' own tests).
  ui-tools = pkgs.runCommand "isla-ui-tools-check" { nativeBuildInputs = [ pkgs.nodejs-slim ]; } ''
    cp -r ${../tools/ui} ui
    node --test ui/tests/*.test.mjs >$out
    cat $out
  '';
  # monitors.js (Displays): no overlap after a resolution change in
  # common layouts, exact reverts, Native and the lost EDID rule.
  monitors-layout =
    pkgs.runCommand "isla-monitors-layout-check" { nativeBuildInputs = [ pkgs.nodejs-slim ]; }
      ''
        mkdir -p shell/services/monitors tools/monitors
        cp ${../shell/services/monitors/monitors.js} shell/services/monitors/monitors.js
        cp ${../tools/monitors/layout-test.mjs} tools/monitors/layout-test.mjs
        node tools/monitors/layout-test.mjs >$out
        cat $out
      '';
  # Home's widget grid: placement and the saved layout.
  home-layout =
    pkgs.runCommand "isla-home-layout-check" { nativeBuildInputs = [ pkgs.nodejs-slim ]; }
      ''
        mkdir -p shell/panel/home tools/home
        cp -r ${../shell/panel/home/layout} shell/panel/home/layout
        cp ${../tools/home/layout-test.mjs} tools/home/layout-test.mjs
        node --test tools/home/layout-test.mjs >$out || { cat $out; exit 1; }
        cat $out
      '';
  # The plugin host's pure rules (shell/services/plugins/{rules,texts}.js).
  plugin-rules =
    pkgs.runCommand "isla-plugin-rules-check" { nativeBuildInputs = [ pkgs.nodejs-slim ]; }
      ''
        mkdir -p shell/services/plugins tools/plugins
        cp ${../shell/services/plugins}/*.js shell/services/plugins/
        cp ${../tools/plugins}/*-test.mjs tools/plugins/
        node --test tools/plugins/*-test.mjs >$out || { cat $out; exit 1; }
        cat $out
      '';
  # Features' registry (shell/services/guide/features.js) names
  # every bind and public IPC call, and only binds that exist; the
  # test plants each kind of drift and expects it caught.
  # The translation gates (docs/i18n/README.md): every language has the same
  # keys and placeholders, every key is used, the shell holds no text.
  i18n =
    pkgs.runCommand "isla-i18n-check"
      {
        nativeBuildInputs = [
          pkgs.nodejs-slim
          pkgs.python3
        ];
      }
      ''
        mkdir -p packages/isla-native/i18n tools
        cp -r ${../shell} shell
        cp -r ${../tools/i18n} tools/i18n
        cp -r ${../tools/calendar} tools/calendar
        cp -r ${../packages/isla-native/i18n/text} packages/isla-native/i18n/text
        node --test tools/i18n/tests/*.test.mjs tools/calendar/*.test.mjs >$out || { cat $out; exit 1; }
        node tools/i18n/text-check.mjs . >>$out || { cat $out; exit 1; }
        PYTHONPATH=${../packages/isla-plugin} python3 -B tools/i18n/keys_check.py . >>$out || { cat $out; exit 1; }
        cat $out
      '';

  # With nothing configured the Hyprland binds are the recorded ones.
  binds = pkgs.runCommand "isla-binds-check" { nativeBuildInputs = [ pkgs.lua5_4 ]; } ''
    mkdir tools
    cp -r ${../modules} modules
    cp -r ${../tools/binds} tools/binds
    bash tools/binds/check.sh >$out
    cat $out
  '';
  features-guide =
    pkgs.runCommand "isla-features-guide-check" { nativeBuildInputs = [ pkgs.nodejs-slim ]; }
      ''
        cp -r ${../shell} shell
        cp -r ${../modules} modules
        mkdir tools
        cp -r ${../tools/guide} tools/guide
        node tools/guide/drift-check.mjs . >$out
        node tools/guide/drift-test.mjs >>$out
        cat $out
      '';
}
