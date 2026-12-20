// Watches the Wi-Fi attempt in flight: its state changes settle the row, and NetworkManager's own give-up gets a backstop.
import QtQuick
import Quickshell.Networking

Item {
    id: watch

    required property var wifi

    Connections {
        target: watch.wifi.pending

        function onStateChanged() {
            if (watch.wifi.pending.state === ConnectionState.Connecting)
                watch.wifi.seen = true;
            Qt.callLater(watch.wifi.settle);
        }

        function onConnectedChanged() {
            Qt.callLater(watch.wifi.settle);
        }

        function onConnectionFailed(reason) {
            watch.wifi.failReason = reason;
            Qt.callLater(watch.wifi.settle);
        }
    }

    // NetworkManager gives up on its own long before this.
    Timer {
        interval: 45000
        running: watch.wifi.pending !== null
        onTriggered: {
            watch.wifi.failReason = -1;
            watch.wifi.fail(watch.wifi.pending);
        }
    }
}
