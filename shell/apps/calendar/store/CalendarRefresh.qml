// The Refresh button's state: syncing from the click until the first account lands (shown 650 ms at least, 10 s at most).
import QtQuick

QtObject {
    id: refresher

    // The helper's connection (CoreProcess): request().
    required property var core

    property bool refreshing: false
    property bool pending: false

    function run() {
        if (refreshing)
            return;
        refreshing = true;
        pending = true;
        minTimer.restart();
        maxTimer.restart();
        core.request("refresh", {}, ok => {
            if (!ok)
                refresher.stop();
        });
    }

    function stop() {
        refreshing = false;
        pending = false;
        minTimer.stop();
        maxTimer.stop();
    }

    // An account finished syncing.
    function synced() {
        pending = false;
        if (!minTimer.running)
            refreshing = false;
    }

    readonly property Timer minTimer: Timer {
        interval: 650
        onTriggered: {
            if (!refresher.pending)
                refresher.refreshing = false;
        }
    }

    readonly property Timer maxTimer: Timer {
        interval: 10000
        onTriggered: refresher.stop()
    }
}
