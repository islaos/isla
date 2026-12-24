// One of the shell's own windows as Hyprland holds it, found by its title: reads its place and size on demand, and sets both at once.
import QtQuick
import Quickshell.Io

// A Wayland client neither knows nor sets its window's place, so both go
// through hyprctl, never polled. A put is one batch, so no read ever falls
// between its resize (which keeps the window's middle) and its move; a
// read asked for meanwhile waits for it. Only the last read is answered.
Item {
    id: root

    required property string title
    // What to do with the window's {address, at, size} once read.
    property var then: null
    readonly property bool reading: then !== null

    // The window was not there (it maps a moment after it is created);
    // again() asks once more.
    signal missing

    function read(callback) {
        then = callback;
        again();
    }

    function again() {
        if (!mover.running)
            clients.running = true;
    }

    function put(win, at, frame) {
        const target = 'window = "address:' + win.address + '" })'; // i18n: not text
        const resize = `dispatch hl.dsp.window.resize({ x = ${frame.width}, y = ${frame.height}, ${target}`; // i18n: not text
        const move = `dispatch hl.dsp.window.move({ x = ${at.x}, y = ${at.y}, ${target}`; // i18n: not text
        mover.command = ["hyprctl", "--batch", resize + " ; " + move];
        mover.running = true;
    }

    function found(text) {
        let win = null;
        try {
            win = JSON.parse(text).find(c => c.title === title && c.mapped) ?? null;
        } catch (e) {}
        const run = then;
        if (!win || !run) {
            missing();
            return;
        }
        then = null;
        run(win);
    }

    Process {
        id: mover

        onExited: if (root.reading)
            clients.running = true
    }

    Process {
        id: clients

        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.found(text)
        }
    }
}
