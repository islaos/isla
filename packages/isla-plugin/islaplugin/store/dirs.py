# Where plugins and their state live, from the XDG variables.
import os
from pathlib import Path


def _xdg(variable, fallback):
    value = os.environ.get(variable)
    return Path(value) if value else Path.home() / fallback


def user_plugins():
    return _xdg("XDG_CONFIG_HOME", ".config") / "isla" / "plugins"


def system_plugins():
    """Plugins placed by Home Manager, read only."""
    return _xdg("XDG_DATA_HOME", ".local/share") / "isla" / "plugins"


def state_file():
    return _xdg("XDG_STATE_HOME", ".local/state") / "isla" / "plugins.json"
