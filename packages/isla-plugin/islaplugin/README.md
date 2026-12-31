# islaplugin

The Python package of the `isla-plugin` command.

`cli.py` parses the command line and `commands.py` runs it over the folders below. `plugins.json` holds what is enabled and each setting, and this package is its only writer. `install` copies or clones a plugin and never runs its code.

<!-- pages:start -->

## Small folders

- `i18n/`: The text files of a plugin: reading them, and what makes the languages differ.
- `model/`: The pure rules of a plugin: manifest, contributions, settings and paths.
- `store/`: Plugin folders and saved state: discovery, install and removal.
- `tools/`: `check`, `new` and the guard that runs a plugin's helper under limits.

## Files

- `__init__.py`: Isla plugin manager: the isla-plugin command.
- `__main__.py`: Entry point of `python -m islaplugin`.
- `cli.py`: isla-plugin's command line.
- `commands.py`: What each subcommand does; `cli` parses the command line.

<!-- pages:end -->
