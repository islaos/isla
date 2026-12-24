# Sandbox

`isla-sandbox`, a headless Hyprland with optional fake system services, where every change is tried.

`isla-sandbox.sh` sources the parts and dispatches the command. `start` makes a directory for the sandbox, enters a namespace of its own, and starts the session bus, Hyprland, the input helper and Quickshell. `--with-system-fakes` adds the fake system services and `--with-audio` a private PipeWire. The namespace hides the host's daemons and devices, but the network and `$HOME` are shared, so tests must not write to real folders.

`default.nix` copies `lib/`, `namespace/`, `fakes/` and some stand-ins from `tools/` into the package, and runs shellcheck on them.

- How to test with it: [`docs/sandbox.md`](../docs/sandbox.md)

<!-- pages:start -->

## Modules

- [`fakes/`](fakes/README.md): The fake services of `isla-sandbox`, so that a test never reaches the real machine or a real account.

## Small folders

- `lib/`: The parts of the `isla-sandbox` command: start and stop, the compositor, input, screenshots, the slow CPU and the usage text.
- `namespace/`: The user, mount, pid and IPC namespace the sandbox runs in, with its private `/run` and `/dev`.

## Files

- `default.nix`: isla-sandbox: runs an Isla config in a headless Hyprland of its own (own D-Bus session, own XDG dirs, virtual monitors and input), so agents test the island without touching the live session.
- `input.c`: isla-sandbox-input: a virtual pointer and a virtual keyboard that stay plugged into a Wayland compositor, driven by one command per stdin line.
- `isla-sandbox.sh`: isla-sandbox: run an Isla config in its own headless Hyprland, so it can be tested (screenshots, pointer, IPC, notifications) without touching the live session.

<!-- pages:end -->
