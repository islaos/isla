# Isla's flake: the shell's modules, its packages and the quality gates.
{
  description = "Isla: a Dynamic Island style Quickshell shell for Hyprland";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      git-hooks,
    }:
    let
      inherit (nixpkgs) lib;
      systems = [ "x86_64-linux" ];
      forAllSystems = f: lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});
    in
    {
      # `modules.isla.enable` turns everything on; see modules/home.nix.
      homeManagerModules.default = ./modules/home.nix;
      # `modules.isla.enable` again, on the system: the Chrome link policy.
      nixosModules.default = ./modules/nixos.nix;

      packages = forAllSystems (
        system: pkgs: {
          isla-files = pkgs.callPackage ./packages/isla-files { };
          quickshell-webengine = pkgs.callPackage ./packages/quickshell-webengine { };
          web-dictionaries = pkgs.callPackage ./packages/web-dictionaries { };
          isla-sandbox = pkgs.callPackage ./sandbox { };
          # The landing page as deployed, see site/README.md.
          site = pkgs.callPackage ./packages/isla-site { };

          # The full checker, see scripts/quality and AGENTS.md, "Code quality".
          quality = import ./scripts/quality {
            inherit pkgs;
            configFile = ./.quality.toml;
            # What qmllint resolves imports against. Plain quickshell: the
            # webengine patch only touches startup, not the QML types, and
            # the plain build comes from the binary cache instead of CI.
            qmlImportPaths = map (pkg: "${pkg}/${pkgs.qt6.qtbase.qtQmlPrefix}") [
              pkgs.qt6.qtdeclarative
              pkgs.quickshell
              pkgs.qt6.qtwebengine
              pkgs.qt6.qtmultimedia
            ];
            clippyReports."packages/isla-files" = pkgs.callPackage ./scripts/quality/clippy.nix {
              package = self.packages.${system}.isla-files;
              confDir = lib.fileset.toSource {
                root = ./packages/isla-files;
                fileset = ./packages/isla-files/clippy.toml;
              };
            };
          };
        }
      );

      apps = forAllSystems (
        system: _: {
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
          # Proves the landing page still bundles.
          inherit (self.packages.${system}) site;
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
