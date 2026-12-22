// `isla-plugins run hello:last`: the last greeting the helper worded.
import QtQuick
import qs.plugin

PluginCommand {
    id: command

    property string last: ""

    Connections {
        target: command.plugin?.helper ?? null

        function onMessage(message) {
            if (message.event === "greeting")
                command.last = message.text;
        }
    }

    function run(argument) {
        return last;
    }
}
