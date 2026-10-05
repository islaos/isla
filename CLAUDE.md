# Isla

A Dynamic Island style shell for Hyprland, written in Quickshell QML: one pill
at the top center that is the bar, the app launcher, notifications, Spotify,
WhatsApp, Slack and a file manager (Isla Files). Private flake, consumed by the
`host-config` NixOS config as its optional `isla` input.

## Layout

|Path|What|
|---|---|
|`shell/`|the Quickshell config (`shell.qml`, views, services, app views)|
|`icons/`|the "Isla" GTK icon theme and its generator (`generate.py`)|
|`sandbox/`|`isla-sandbox`, a headless Hyprland harness for testing|
|`packages/isla-files/`|Rust core of Isla Files (see `DESIGN.md`, `PROTOCOL.md`)|
|`packages/quickshell-webengine/`|Quickshell patched for QtWebEngine|
|`modules/home.nix`|Home Manager module: service, links, portal, icons, binds|
|`modules/hyprland.conf`|Isla's Hyprland binds and rules, appended by the module|
|`modules/nixos.nix`|NixOS module: the Chrome link policy|
|`docs/sandbox.md`|how to test|

## Flake outputs

- `homeManagerModules.default`: option `modules.isla.enable` (default off) and
  `modules.isla.iconStyle` (`tile`, `mono`, `color`). Expects Hyprland and
  Noctalia (`programs.noctalia`) in the same Home Manager config.
- `nixosModules.default`: option `modules.isla.enable` (default off).
- `packages.x86_64-linux`: `isla-files`, `quickshell-webengine`, `isla-sandbox`.
- `apps.x86_64-linux.isla-sandbox`.

## Testing

Read `docs/sandbox.md` before testing any change. All testing happens in
`isla-sandbox`, never on the live session: do not stop the user's `quickshell`
service, move the real pointer, or `hyprctl reload` the user's Hyprland.

```bash
nix run .#isla-sandbox -- start ./shell
nix flake check --no-build
nice -n 19 nix build --max-jobs 2 --cores 4 .#isla-files .#isla-sandbox
```

To try uncommitted changes in the real session, the user runs
`switch --isla-local` in host-config, which builds against this checkout.

## Rules

- English for all code, comments, docs and commits. No em or en dashes.
- No employer names, no personal data.
- Commit titles are `type(scope): lowercase imperative`, at most 50
  characters, with a `- ` bullet body and the last line exactly
  `Co-Authored-By: Claude <noreply@anthropic.com>`.
- `nix fmt` before committing.
