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
        import ./nix/packages.nix {
          inherit
            self
            lib
            islaQt
            islaos
            ;
        } system pkgs
        // (import ./nix/coverage.nix { inherit self lib; } system pkgs).packages
      );

      apps = forAllSystems (import ./nix/apps.nix { inherit self lib; });

      # The pre-commit hook: the fast gates (everything but qmllint and
      # clippy). `nix develop` installs it.
      checks = forAllSystems (
        system: pkgs:
        import ./nix/checks.nix { inherit self lib git-hooks; } system pkgs
        // import ./nix/native-checks.nix { inherit self lib; } system pkgs
        // (import ./nix/coverage.nix { inherit self lib; } system pkgs).checks
      );

      devShells = forAllSystems (
        system: pkgs: {
          default = pkgs.mkShell {
            inherit (self.checks.${system}.pre-commit) shellHook;
            packages = self.checks.${system}.pre-commit.enabledPackages;
          };
        }
      );

      # `nix fmt` formats every language that has a formatter; the gate checks the same ones.
      formatter = forAllSystems (
        _: pkgs:
        pkgs.nixfmt-tree.override {
          runtimeInputs = [ pkgs.clang-tools ];
          settings.formatter.clang-format = {
            command = "clang-format";
            options = [ "-i" ];
            includes = [
              "*.c"
              "*.cpp"
              "*.frag"
              "*.h"
            ];
          };
        }
      );
    };
}
