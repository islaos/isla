// `isla-plugins run hello:show`: opens the greeter, or closes it; `raise` brings it up by itself.
import QtQuick
import qs.plugin

PluginCommand {
    function run(argument) {
        if (argument === "raise")
            return String(plugin.raise("greeter"));
        plugin.toggle("greeter");
        return plugin.openView;
    }
}
