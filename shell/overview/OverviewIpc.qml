// The isla-overview IPC target: opens, closes or toggles the workspace overview, and reports its state.
import Quickshell.Io

// `qs -c isla ipc call isla-overview toggle` (Super+grave in
// modules/hyprland.conf), or open, close; status answers {shown, screen,
// monitors, selected} as JSON.
IpcHandler {
    target: "isla-overview"

    function toggle(): void {
        Overview.toggle();
    }

    function open(): void {
        Overview.open();
    }

    function close(): void {
        Overview.close();
    }

    function status(): string {
        return JSON.stringify({
            shown: Overview.shown,
            screen: Overview.screen,
            monitors: Overview.monitors.map(m => m.name),
            selected: Overview.selected ? Overview.selected.id : null
        });
    }
}
