{
  description = "Isla: a Dynamic Island style Quickshell shell for Hyprland";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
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
        _: pkgs: {
          isla-files = pkgs.callPackage ./packages/isla-files { };
          quickshell-webengine = pkgs.callPackage ./packages/quickshell-webengine { };
          isla-sandbox = pkgs.callPackage ./sandbox { };
        }
      );

      # `nix run .#isla-sandbox -- start ./shell`, see docs/sandbox.md.
      apps = forAllSystems (
        system: _: {
          isla-sandbox = {
            type = "app";
            program = lib.getExe self.packages.${system}.isla-sandbox;
            meta.description = "Run an Isla config in a headless Hyprland of its own";
          };
        }
      );

      formatter = forAllSystems (_: pkgs: pkgs.nixfmt-tree);
    };
}
