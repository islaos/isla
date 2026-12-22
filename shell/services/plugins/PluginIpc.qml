// The `isla-plugins` IPC target: the commands plugins add, and each plugin's state.
import QtQuick
import Quickshell.Io
import qs.services.plugins.registry

// `qs -c isla ipc call isla-plugins run hello:greet world`
IpcHandler {
    target: "isla-plugins"

    // The enabled plugins load with the shell.
    Component.onCompleted: PluginHost.start()

    function run(command: string, argument: string): string {
        return PluginRegistry.command(command, argument);
    }

    function status(): string {
        return JSON.stringify(Object.keys(PluginHost.instances).sort().map(id => ({
                    id: id,
                    failure: PluginHost.failure(PluginHost.instances[id].entry)
                })));
    }
}
