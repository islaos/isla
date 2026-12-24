# islaOS graphical installer

The graphical installer of the islaOS live ISO: Calamares with Isla's look and an islaOS install job.

Calamares' own modules partition and mount the disk. The `islaos` job then writes the flake and runs `nixos-install`, as `install.sh` in the parent folder does. `package.nix` builds the config, and `install-islaos` (`default.nix`) renders the branding in the live user's colors before it starts Calamares as root. A theme that fails to render must never block an install.

- The pages, the config files and legacy BIOS: [`docs/islaos/islaos.md`](../../../docs/islaos/islaos.md)

<!-- pages:start -->

## Small folders

- `branding/`: Templates of Isla's look: the stylesheet, the step rail and navigation, the slideshow and the marks.
- `config/`: The sequence of pages and jobs and the settings of each Calamares module.
- `modules/`: The `islaos` install job, in Python.
- `tests/`: Tests of the choices the job writes and of the legacy BIOS checks, run by the flake check `installer-tests`.
- `theme/`: Fills the branding templates with Isla's colors.

## Files

- `default.nix`: The graphical installer on the live ISO: nixpkgs' Calamares (kpmcore partitioning) with islaOS' config and branding, offered by the Isla shell at live start and from its Install islaOS button and a launcher entry.
- `package.nix`: islaOS' Calamares config: settings and module confs, the `islaos` install job and the branding.

<!-- pages:end -->
