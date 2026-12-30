// Raises the window a browser or player process shows a title in, waiting a moment for the title to change.
import QtQuick
import Quickshell.Hyprland
import qs.services.system
import "sources.js" as Sources

Item {
    id: root

    property int _pid: 0
    property string _title: ""
    property int _tries: 0

    // A browser's title follows a tab change a few frames later; once the
    // tries run out any window of the process does.
    function raise(pid, title) {
        _pid = pid;
        _title = title;
        _tries = 8;
        // Quickshell reads a window's process only when asked.
        Hyprland.refreshToplevels();
        retry.restart();
    }

    function windows() {
        return Hyprland.toplevels.values.map(t => ({
                    pid: t.lastIpcObject?.pid ?? 0,
                    title: t.title ?? "",
                    toplevel: t
                }));
    }

    function attempt() {
        const all = windows();
        _tries--;
        const found = Sources.windowOf(all, _pid, _title) ?? (_tries <= 0 ? all.find(w => w.pid === _pid) : null);
        if (found) {
            retry.stop();
            Windows.focus(found.toplevel);
        } else if (_tries <= 0) {
            retry.stop();
        }
    }

    Timer {
        id: retry

        interval: 50
        repeat: true
        onTriggered: root.attempt()
    }
}
