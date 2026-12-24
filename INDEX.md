# Isla index

The areas of the repository. Start here, open the page of the area you need, and follow its links down: each page covers one module and lists only what is directly inside it.

Read a module's page before changing it, and only the modules your task touches. The rules that hold everywhere are in [`AGENTS.md`](AGENTS.md); guides by subject are in [`docs/`](docs/README.md).

The lists are generated: `nix run .#quality -- --write-index`.

<!-- pages:start -->

## Modules

- [`distro/`](distro/README.md): Packaging and installer for distributions other than NixOS: Arch Linux.
- [`docs/`](docs/README.md): Guides by subject: how to work on Isla, how it is built, and the decisions behind each feature.
- [`examples/`](examples/README.md): Example plugins to start from.
- [`icons/`](icons/README.md): The Isla GTK icon theme and the scripts that generate it.
- [`modules/`](modules/README.md): The Home Manager and NixOS modules that install Isla, and islaOS built on them.
- [`nix/`](nix/README.md): The flake's parts: packages, apps, checks and the environment of the UI tests.
- [`packages/`](packages/README.md): The programs and native modules the shell needs besides QML, each built on its own by Nix.
- [`sandbox/`](sandbox/README.md): `isla-sandbox`, a headless Hyprland with fake system services, where every change is tried.
- [`scripts/`](scripts/README.md): The quality checker that gates every change.
- [`shell/`](shell/README.md): The Quickshell (QML) configuration that draws the whole desktop shell.
- [`site/`](site/README.md): The site at https://islaos.org for islaOS: NixOS, Hyprland and Isla, the Quickshell desktop, as one system.
- [`storybook/`](storybook/README.md): Isla's component reference: each widget and view of the shell as a React story, drawn on the shell's own theme tokens and moved by a port of its spring.
- [`tools/`](tools/README.md): Test drivers, stand-ins for real services and measuring scripts, one folder per subject.

## Files

- `flake.nix`: Isla's flake: the shell's modules, its packages and the quality gates.

<!-- pages:end -->
