// The base of a plugin's IPC command: `isla-plugins run <plugin>:<id> <argument>`.
import QtQuick

QtObject {
    property PluginContext plugin: null
    default property list<QtObject> children

    function run(argument) {
        return "";
    }
}
