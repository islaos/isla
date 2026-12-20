// The DDC bus map's cache file: loaded on first need (then the screens are checked and a pending refresh runs), written after each detect, with its folder made.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: cache

    required property var session

    function save(displays) {
        file.setText(JSON.stringify({
            "displays": displays
        }));
    }

    FileView {
        id: file

        path: cache.session.started ? cache.session.cachePath : ""
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                cache.session.displays = JSON.parse(text()).displays ?? {};
                cache.session.ready = true;
                cache.session.check(false);
                if (cache.session.refreshDue)
                    cache.session.refresh();
            } catch (e) {
                cache.session.detect();
            }
        }
        onLoadFailed: cache.session.detect()
    }

    Process {
        running: cache.session.started
        command: ["mkdir", "-p", cache.session.cachePath.slice(0, cache.session.cachePath.lastIndexOf("/"))]
    }
}
