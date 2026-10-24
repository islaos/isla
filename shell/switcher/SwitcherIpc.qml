// The isla-switcher IPC target: steps, commits or cancels the window switcher from a script, as the Alt+Tab binds do through Hyprland's events, and reports its state.
import Quickshell.Io

// `qs -c isla ipc call isla-switcher next` (or prev, commit, cancel;
// status answers {armed, shown, screen, windows, selected} as JSON). The
// binds in modules/hyprland.conf use Hyprland's `event` dispatcher
// instead, which keeps a quick tap's events in order (Switcher.qml).
IpcHandler {
    target: "isla-switcher"

    function next(): void {
        Switcher.step(1);
    }

    function prev(): void {
        Switcher.step(-1);
    }

    function commit(): void {
        Switcher.commit();
    }

    function cancel(): void {
        Switcher.cancel();
    }

    function status(): string {
        return JSON.stringify({
            armed: Switcher.armed,
            shown: Switcher.shown,
            screen: Switcher.screen,
            windows: Switcher.windows.map(t => t.title),
            selected: Switcher.selected
        });
    }
}
