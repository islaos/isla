# isla-sandbox GameMode: a fake gamemoded (com.feralinteractive.GameMode) on the sandbox's session bus, whose games come and go from Mock methods.
#
# Loaded on the sandbox's own session bus by `isla-sandbox start
# --with-system-fakes` and driven by `isla-sandbox fake gamemode ...`.
# `ListGames`, `ClientCount`, `GameRegistered` and `GameUnregistered` and
# each game's `ProcessId` and `Executable` are as gamemoded has them; games
# are only registered through `IslaGame`, never by a real process.
import json

import dbus
from dbusmock import MOCK_IFACE

BUS_NAME = "com.feralinteractive.GameMode"
MAIN_OBJ = "/com/feralinteractive/GameMode"
MAIN_IFACE = "com.feralinteractive.GameMode"
SYSTEM_BUS = False
GAME_IFACE = MAIN_IFACE + ".Game"
FIRST_PID = 4200


def load(mock, parameters):
    mock.isla_games = {}
    mock.isla_next_pid = FIRST_PID
    mock.AddProperties(MAIN_IFACE, {"ClientCount": dbus.Int32(0)})
    mock.AddMethods(MAIN_IFACE, [("ListGames", "", "a(io)", list_games)])


def game_path(pid):
    return dbus.ObjectPath(f"{MAIN_OBJ}/Games/{pid}")


def list_games(mock):
    return dbus.Array(
        [dbus.Struct((dbus.Int32(pid), game_path(pid)), signature="io") for pid in mock.isla_games], signature="(io)"
    )


def add_game(mock, exe):
    pid = mock.isla_next_pid
    mock.isla_next_pid += 1
    mock.isla_games[pid] = exe
    mock.AddObject(game_path(pid), GAME_IFACE, {"ProcessId": dbus.Int32(pid), "Executable": dbus.String(exe)}, [])
    mock.EmitSignal(MAIN_IFACE, "GameRegistered", "io", [dbus.Int32(pid), game_path(pid)])


def remove_games(mock):
    for pid in list(mock.isla_games):
        mock.isla_games.pop(pid)
        mock.RemoveObject(game_path(pid))
        mock.EmitSignal(MAIN_IFACE, "GameUnregistered", "io", [dbus.Int32(pid), game_path(pid)])


@dbus.service.method(MOCK_IFACE, in_signature="bs", out_signature="")
def IslaGame(self, on, exe):
    """on: one more game runs EXE under a fake pid; off: every game ends."""
    if on:
        add_game(self, str(exe))
    else:
        remove_games(self)
    self.UpdateProperties(MAIN_IFACE, {"ClientCount": dbus.Int32(len(self.isla_games))})


@dbus.service.method(MOCK_IFACE, in_signature="", out_signature="s")
def IslaState(self):
    """The games running now, as JSON."""
    return json.dumps({"clients": [{"pid": pid, "exe": exe} for pid, exe in self.isla_games.items()]})
