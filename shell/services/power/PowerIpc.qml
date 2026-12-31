// The `isla-power` IPC target: the power mode (cycle, set, get), as the Power mode tile and the Power page set it.
import QtQuick
import Quickshell.Io

// `qs -c isla ipc call isla-power cycle`, `... set <mode>`, `... get`. A
// mode is power-saver (or saver), balanced or performance. cycle and set
// print the mode asked for (ppd reports it a moment later), get the one
// ppd reports; a bad mode prints the usage. shell.qml creates it.
IpcHandler {
    target: "isla-power"

    function cycle(): string {
        return Power.cycle();
    }

    function set(mode: string): string {
        return Power.set(mode) ? (mode === "saver" ? "power-saver" : mode) : "mode is power-saver, balanced or performance"; // i18n: not text
    }

    function get(): string {
        return Power.mode;
    }
}
