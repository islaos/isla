// Runs a launcher result: a system tile or action, an app (flown from its row), or a desktop entry.
import QtQuick
import qs.services.island
import qs.services.state

QtObject {
    function run(result, item) {
        if (!result)
            return;
        if (result.system) {
            if (result.system.tile)
                result.system.tile.toggle();
            else
                result.system.act(IslaState.launcherScreen);
        } else if (result.app) {
            Flight.mark(result.app, "launcher", item, IslaState.launcherScreen, {
                x: 10,
                y: 12,
                size: 28
            });
            result.app.openRequested(IslaState.launcherScreen);
            IslaState.closeLauncher();
        } else {
            IslaState.launch(result.entry);
        }
    }
}
