// `isla-plugins run hello:greet <name>`.
import QtQuick
import qs.plugin

PluginCommand {
    function run(argument) {
        plugin.helper.request("greet", {
            who: argument || "world"
        });
        return "ok";
    }
}
