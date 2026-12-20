# islaOS's flake outputs: the live system and its ISO, the VM and the installed-system template (docs/islaos/islaos.md).
{
  self,
  nixpkgs,
  home-manager,
}:
let
  system = "x86_64-linux";
  mk =
    modules:
    nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit self; };
      modules = [ (import ./system.nix { inherit self home-manager; }) ] ++ modules;
    };
  vm = mk [ ./vm.nix ];
  live = mk [ ./live.nix ];
  pkgs = nixpkgs.legacyPackages.${system};
in
{
  nixosConfigurations = {
    islaos-live = live;
    islaos-vm = vm;
    islaos = mk [ ./installed.nix ];
  };
  islaosIso = live.config.system.build.isoImage;
  islaosVm = import ./vm-app.nix {
    inherit pkgs;
    vm = vm.config.system.build.vm;
  };
}
