// The bookkeeping a polled CLI shares: a read is trusted only when no command ran since it was asked, and one asked while another still runs repeats once that ends.
import QtQuick
import ".."

QtObject {
    id: root

    property int commands: 0
    property int from: 0
    property bool again: false

    // No command ran since the running poll was taken.
    readonly property bool current: from === commands

    // A command started or finished.
    function bump() {
        commands++;
    }

    // Takes the poll slot; false (and a repeat later) while `running`.
    function take(running) {
        if (running) {
            again = true;
            return false;
        }
        from = commands;
        return true;
    }

    // A poll ended: true when another was asked meanwhile.
    function repeat() {
        const r = again;
        again = false;
        return r;
    }
}
