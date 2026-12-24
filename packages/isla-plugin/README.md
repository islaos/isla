# isla-plugin

The command that installs and manages plugins.

People run it to create, check, install and enable plugins. The shell uses it too: it lists plugins and changes them through it, and starts each plugin's helper under its guard. It is written in Python, in `islaplugin/`.

- Writing a plugin: [`docs/plugins`](../../docs/plugins/README.md)
- Helpers and the guard: [`docs/plugins/protocol.md`](../../docs/plugins/protocol.md)
- The shell's side: [`shell/services/plugins`](../../shell/services/plugins)

<!-- pages:start -->

## Modules

- [`islaplugin/`](islaplugin/README.md): The Python package of the `isla-plugin` command.

## Small folders

- `tests/`: Tests of the command and the helper guard.

## Files

- `default.nix`: isla-plugin: the plugin CLI (install, enable, check) and the helpers' guard, see docs/plugins.

<!-- pages:end -->
