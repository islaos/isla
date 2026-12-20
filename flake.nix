# Isla's flake: the shell's modules, its packages and the quality gates.
{
  description = "Isla: a Dynamic Island style Quickshell shell for Hyprland";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # Isla's own Qt stack (qtbase, the patched qtwebengine, qtmultimedia,
    # quickshell), pinned apart from the consumer's nixpkgs so the hours
    # long QtWebEngine rebuild only happens when this pin moves. Bump it on
    # purpose, then rebuild and refill the binary cache (docs/qt.md).
    nixpkgs-isla.url = "github:nixos/nixpkgs/c59305bab2065cfecc4944690d9eedbb56f3a9fa";
    # The live user's and the installed user's Home Manager (islaOS, docs/islaos/islaos.md).
    home-manager = {
      url = "github:nix-community/home-manager/6a13737c0ed27c7c285f59e3be423ed972aa605f";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-isla,
      home-manager,
      git-hooks,
    }:
    let
      inherit (nixpkgs) lib;
      systems = [ "x86_64-linux" ];
      forAllSystems = f: lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});

      # nixpkgs-isla with Isla's Qt scope, and Quickshell built against it.
      islaQt =
        system:
        let
          pkgs = nixpkgs-isla.legacyPackages.${system};
          qt6 = pkgs.callPackage ./packages/qtwebengine-vsync { };
        in
        {
          inherit pkgs qt6;
          quickshell = pkgs.quickshell.override { inherit qt6; };
          isla-motion = pkgs.callPackage ./packages/isla-motion { inherit qt6; };
        };

      islaos = import ./modules/islaos {
        inherit self nixpkgs home-manager;
      };
    in
    {
      # `modules.isla.enable` turns everything on; see modules/home.nix.
      homeManagerModules.default = lib.modules.importApply ./modules/home.nix { inherit self; };
      # `modules.isla.enable` again, on the system: the Chrome link policy.
      nixosModules.default = ./modules/nixos.nix;
      # islaOS: the live system, the VM and the installed template.
      inherit (islaos) nixosConfigurations;

      packages = forAllSystems (
        system: pkgs:
        let
          isla = islaQt system;
        in
        {
          isla-files = pkgs.callPackage ./packages/isla-files { };
          # Google Calendar through GNOME Online Accounts, for shell/apps/calendar.
          isla-calendar = pkgs.callPackage ./packages/isla-calendar { };
          # Gmail over IMAP and SMTP through GNOME Online Accounts, for
          # shell/apps/mail.
          isla-mail = pkgs.callPackage ./packages/isla-mail { };
          # The Paseo daemon's agents and prompts, for shell/services/paseo.
          isla-paseo = pkgs.callPackage ./packages/isla-paseo { };
          # The BlueZ pairing agent and the System glance's sampler, for
          # shell/services/core/IslaSystem.qml.
          isla-system = pkgs.callPackage ./packages/isla-system { };
          # Isla's C++ QML modules outside Quickshell's build (Isla.Graph):
          # on nixpkgs-isla's stock Qt, away from the patched scope's rebuilds.
          isla-native = isla.pkgs.callPackage ./packages/isla-native { };
          # The video wallpaper's sandboxed decoder (libmpv, EGL), on
          # nixpkgs-isla's mpv; `.headless` is its test client and flood
          # player, `.flood` the same with the frame flood as main program.
          isla-wallpaper-player = isla.pkgs.callPackage ./packages/isla-wallpaper-player { };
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
          quickshell-webengine = isla.pkgs.callPackage ./packages/quickshell-webengine {
            inherit (isla) qt6 quickshell isla-motion;
          };
          web-dictionaries = isla.pkgs.callPackage ./packages/web-dictionaries { inherit (isla) qt6; };
          isla-sandbox = pkgs.callPackage ./sandbox { inherit (self.packages.${system}) web-dictionaries; };
          # The landing page as deployed, see site/README.md.
          site = pkgs.callPackage ./packages/isla-site { };
          # Isla's component reference as static files, see storybook/README.md.
          storybook = pkgs.callPackage ./packages/isla-storybook { };
          # islaOS, the bootable ISO (docs/islaos/islaos.md).
          islaos-iso = islaos.islaosIso;
          islaos-vm = islaos.islaosVm;

          # The full checker, see scripts/quality and AGENTS.md, "Code quality".
          quality = import ./scripts/quality {
            inherit pkgs;
            configFile = ./.quality.toml;
            # What qmllint resolves imports against. Plain quickshell: the
            # webengine patch only touches startup, not the QML types, and
            # the plain build comes from the binary cache instead of CI.
            # Isla.Motion is built on the same Qt: qmllint reads its qmltypes.
            qmlImportPaths = map (pkg: "${pkg}/${pkgs.qt6.qtbase.qtQmlPrefix}") [
              pkgs.qt6.qtdeclarative
              pkgs.quickshell
              (pkgs.callPackage ./packages/isla-motion { })
              (pkgs.callPackage ./packages/isla-native { })
              pkgs.qt6.qtwebengine
              pkgs.qt6.qtmultimedia
            ];
            # One clippy report per crate in .quality.toml's rust_crates.
            clippyReports = lib.listToAttrs (
              map
                (crate: {
                  name = "packages/${crate}";
                  value = pkgs.callPackage ./scripts/quality/clippy.nix {
                    package = self.packages.${system}.${crate};
                    confDir = lib.fileset.toSource {
                      root = ./packages + "/${crate}";
                      fileset = ./packages + "/${crate}/clippy.toml";
                    };
                  };
                })
                [
                  "isla-files"
                  "isla-calendar"
                  "isla-mail"
                  "isla-paseo"
                  "isla-system"
                ]
            );
          };
        }
      );

      apps = forAllSystems (
        system: pkgs:
        let
          qualityLite = import ./scripts/quality {
            inherit pkgs;
            configFile = ./.quality.toml;
          };
        in
        {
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
              export PATH=${lib.makeBinPath [ pkgs.nodejs-slim self.packages.${system}.isla-sandbox ]}:$PATH
              root=$(${lib.getExe pkgs.git} rev-parse --show-toplevel)
              exec node "$root/tools/ui/ui-check.mjs" --config "$root/shell" "$@"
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
              exec node "$root/tools/ui/storybook-check.mjs" "$@"
            ''}";
            meta.description = "Render every Storybook story and diff the key ones against goldens";
          };
          # The gates without qmllint and clippy, which need the shell's Qt
          # and the crates built: CI's site and storybook areas run this.
          quality-fast = {
            type = "app";
            program = "${pkgs.writeShellScript "quality-fast" ''
              exec ${lib.getExe qualityLite} --fast "$@"
            ''}";
            meta.description = "Run Isla's fast quality gates (no qmllint, no clippy)";
          };
        }
      );

      # The pre-commit hook: the fast gates (everything but qmllint and
      # clippy). `nix develop` installs it.
      checks = forAllSystems (
        system: pkgs: {
          pre-commit = git-hooks.lib.${system}.run {
            src = ./.;
            hooks = {
              nixfmt.enable = true;
              # statix, deadnix, shellcheck and rustfmt run inside the
              # checker, which ratchets their findings against the baseline.
              quality = {
                enable = true;
                name = "quality";
                entry = "${
                  lib.getExe (
                    import ./scripts/quality {
                      inherit pkgs;
                      configFile = ./.quality.toml;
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
                cp -r ${./scripts/quality} quality
                chmod -R u+w quality
                cd quality
                HOME=$TMPDIR python3 -B -m unittest discover -s tests -t . >$out 2>&1 || { cat $out; exit 1; }
                cat $out
              '';
          # tools/ui's PNG codec and image diff (the UI checks' own tests).
          ui-tools =
            pkgs.runCommand "isla-ui-tools-check" { nativeBuildInputs = [ pkgs.nodejs-slim ]; }
              ''
                cp -r ${./tools/ui} ui
                node --test ui/tests/*.test.mjs >$out
                cat $out
              '';
          # monitors.js (Displays): no overlap after a resolution change in
          # common layouts, exact reverts, Native and the lost EDID rule.
          monitors-layout =
            pkgs.runCommand "isla-monitors-layout-check" { nativeBuildInputs = [ pkgs.nodejs-slim ]; }
              ''
                mkdir -p shell/services/monitors tools/monitors
                cp ${./shell/services/monitors/monitors.js} shell/services/monitors/monitors.js
                cp ${./tools/monitors/layout-test.mjs} tools/monitors/layout-test.mjs
                node tools/monitors/layout-test.mjs >$out
                cat $out
              '';
          # Features' registry (shell/services/guide/features.js) names
          # every bind and public IPC call, and only binds that exist; the
          # test plants each kind of drift and expects it caught.
          features-guide =
            pkgs.runCommand "isla-features-guide-check" { nativeBuildInputs = [ pkgs.nodejs-slim ]; }
              ''
                cp -r ${./shell} shell
                cp -r ${./modules} modules
                mkdir tools
                cp -r ${./tools/guide} tools/guide
                node tools/guide/drift-check.mjs . >$out
                node tools/guide/drift-test.mjs >>$out
                cat $out
              '';
          # Isla.Emoji's parity and model tests (packages/isla-native/emoji/
          # tests) on the emoji list the shell reads; CI builds it by name.
          # The parity test's one function compares about 8500 full result
          # lists (about 90 s here), so its Qt Test watchdog is raised to
          # 20 min in emoji/CMakeLists.txt, for that test only.
          isla-native-emoji = self.packages.${system}.isla-native.overrideAttrs (old: {
            pname = "isla-native-emoji-check";
            doCheck = true;
            cmakeFlags = old.cmakeFlags ++ [ (lib.cmakeFeature "ISLA_EMOJI_TEST" old.passthru.emojiTest) ];
          });
          # Isla.Wave's Cycle easing test (packages/isla-native/wave/tests):
          # spline lists as QML hands them over, list<real> properties
          # included. CI builds it by name.
          isla-native-wave = self.packages.${system}.isla-native.overrideAttrs (old: {
            pname = "isla-native-wave-check";
            doCheck = true;
            cmakeFlags = old.cmakeFlags ++ [
              (lib.cmakeBool "ISLA_WAVE_TESTS" true)
              (lib.cmakeFeature "ISLA_QT_QML" old.passthru.qtQml)
            ];
          });
          # Isla.Wallpaper's tests (packages/isla-native/wallpaper/tests):
          # FenceWait (a dropped frame never fires, even on a reused fd
          # number) and VideoFile (a Workshop video opens only beneath its
          # item, through no symlink).
          isla-native-wallpaper = self.packages.${system}.isla-native.overrideAttrs (old: {
            pname = "isla-native-wallpaper-check";
            doCheck = true;
            cmakeFlags = old.cmakeFlags ++ [ (lib.cmakeBool "ISLA_WALLPAPER_TESTS" true) ];
          });
          # Isla.Viewer's tests (packages/isla-native/viewer/tests): the
          # picture magic bytes and the viewer's file caps (sparse files),
          # and ViewPort's fit, zoom step, zoom at a point and pan clamp.
          isla-native-viewer = self.packages.${system}.isla-native.overrideAttrs (old: {
            pname = "isla-native-viewer-check";
            doCheck = true;
            cmakeFlags = old.cmakeFlags ++ [ (lib.cmakeBool "ISLA_VIEWER_TESTS" true) ];
          });
          # isla-wallpaper-player's libFuzzer harness over the packet checks,
          # its Session state machine, real fd passing through receive() and
          # Isla's intake machines, fixed seed and run count (about a
          # minute); its log is the output.
          isla-wallpaper-player-fuzz = self.packages.${system}.isla-wallpaper-player.fuzz;
          # isla-files' thumbnail sandbox (src/thumbs/sandbox/): hostile stub
          # tools' escapes, exec and memory and thread bombs all fail, a run
          # the jail never confirmed is refused, and mp4, webm, mkv and PDF
          # thumbnails come out through bubblewrap, Landlock and seccomp. They
          # need user namespaces in the build, so the package's own build
          # skips them (#[ignore]).
          isla-files-sandbox = self.packages.${system}.isla-files.overrideAttrs (old: {
            pname = "isla-files-sandbox-check";
            nativeCheckInputs = (old.nativeCheckInputs or [ ]) ++ [
              pkgs.bubblewrap
              pkgs.ffmpeg-headless
              pkgs.poppler-utils
              pkgs.python3
            ];
            checkFlags = (old.checkFlags or [ ]) ++ [
              "--include-ignored"
              "thumbs::"
            ];
          });
        }
      );

      devShells = forAllSystems (
        system: pkgs: {
          default = pkgs.mkShell {
            inherit (self.checks.${system}.pre-commit) shellHook;
            packages = self.checks.${system}.pre-commit.enabledPackages;
          };
        }
      );

      formatter = forAllSystems (_: pkgs: pkgs.nixfmt-tree);
    };
}
