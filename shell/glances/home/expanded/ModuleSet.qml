pragma Singleton

// Which modules Home expanded can show right now: the built in ones with something to show and the plugins' own.
import QtQuick
import Quickshell
import qs.services.calendar
import qs.services.plugins.registry
import qs.services.system

// A built in module with nothing to show is left out: media while no
// player is up, the event while Calendar.next is null, the weather until it
// loads. A plugin's is its glance's id, "<plugin>/<glance>": left out while
// that glance is not loaded, not available or has no `expanded`. The saved
// list keeps every id either way.
Singleton {
    function pluginOf(name) {
        return PluginRegistry.glances.find(g => g.name === name && g.expanded !== null && g.available) ?? null;
    }

    function has(name) {
        switch (name) {
        case "date":
        case "clock":
        case "workspaces":
        case "status":
            return true;
        case "media":
            return Media.active;
        case "event":
            return Calendar.next !== null;
        case "weather":
            return Weather.ready;
        }
        return pluginOf(name) !== null;
    }
}
