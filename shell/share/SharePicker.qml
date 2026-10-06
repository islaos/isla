pragma Singleton

// Screen share requests from isla-share-picker: the pending one, its windows, and the answer written back.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.apps.slack
import qs.services.desktop
import qs.services.state

// xdg-desktop-portal-hyprland runs isla-share-picker (modules/home.nix) for
// every ScreenCast session. The script opens a FIFO and calls `pickShare`
// (shell.qml) with its path and the portal's XDPH_WINDOW_SHARING_LIST, then
// waits on the FIFO for one line: "screen:<output>", "window:<handle>",
// "region" (the script runs slurp) or an empty line to cancel.
// SharePickerView shows the request on `screen` and answers through
// `answer`.
Singleton {
    id: root

    // The pending request, or null: {fifo, windows: [{handle, cls, title,
    // app, icon}], app (who asks, best guess), detail}.
    property var request: null
    // Output name the picker shows on: the focused monitor at request time.
    property string screen: ""
    // What was last shared, for the island's sharing segment: {kind
    // ("screen", "window", "region"), label, at (ms)}, or null.
    property var shared: null

    // Opens the picker for a new request; one still pending is cancelled.
    function open(fifo, list) {
        if (request !== null)
            write(request.fifo, "");
        IslaState.closeLauncher();
        screen = IslaState.targetScreen("");
        request = {
            fifo: fifo,
            windows: windows(list),
            detail: detail()
        };
    }

    // Answers the pending request with one line ("" cancels) and closes it.
    function answer(line, label) {
        if (request === null)
            return;
        write(request.fifo, line);
        if (line !== "")
            shared = {
                kind: line.split(":")[0],
                label: label || "",
                at: Date.now()
            };
        request = null;
    }

    function cancel() {
        answer("", "");
    }

    // The script behind `fifo` stopped waiting: its request goes, unanswered.
    function drop(fifo) {
        if (request !== null && request.fifo === fifo)
            request = null;
    }

    // The writer never blocks: it opens the FIFO read-write, so a script that
    // already gave up cannot hang it, and it never creates a file in its place.
    function write(fifo, line) {
        Quickshell.execDetached(["sh", "-c", "[ -p \"$2\" ] && exec 3<>\"$2\" && printf '%s\\n' \"$1\" >&3", "sh", line, fifo]);
    }

    // The subtitle: Slack's huddle when one is live (the island's Slack is
    // the usual asker), else a plain line.
    function detail() {
        const huddle = SlackCalls.huddle;
        if (huddle === null || !huddle.channel)
            return "Pick what the app may show: a screen, a window or a region.";
        const channel = huddle.channel.replace(/^#/, "");
        return "Slack wants to show it in the huddle in #" + channel + ".";
    }

    // Parses XDPH_WINDOW_SHARING_LIST: per window
    // "<handle>[HC>]<class>[HT>]<title>[HE>]<address>[HA>]", the address
    // being Hyprland's window address in decimal (0 when unknown).
    function windows(list) {
        const result = [];
        for (const chunk of String(list || "").split("[HA>]")) {
            const m = /^(\d+)\[HC>\]([\s\S]*)\[HT>\]([\s\S]*)\[HE>\](\d*)$/.exec(chunk);
            if (m)
                result.push(window(m[1], m[2], m[3], m[4]));
        }
        return result;
    }

    // One window, its class completed and app named from Hyprland's
    // toplevel and the desktop entries. With no entry the class names it:
    // its last reverse-DNS word ("dev.zed.Zed" is Zed), for the icon too.
    function window(handle, cls, title, address) {
        const toplevel = toplevelAt(address);
        const klass = cls || (toplevel && toplevel.wayland ? toplevel.wayland.appId : "");
        const entry = klass ? DesktopEntries.heuristicLookup(klass) : null;
        const word = klass.substring(klass.lastIndexOf(".") + 1);
        const icon = name => name ? Quickshell.iconPath(name, true) : "";
        return {
            handle: handle,
            title: title || (toplevel ? toplevel.title : "") || klass,
            app: entry ? entry.name : word.charAt(0).toUpperCase() + word.slice(1),
            icon: icon(entry ? entry.icon : "") || icon(klass) || icon(word.toLowerCase()) || AppIcons.lookup([klass, word])
        };
    }

    function toplevelAt(address) {
        const n = Number(address);
        if (!n)
            return null;
        const hex = n.toString(16);
        return Hyprland.toplevels.values.find(t => t.address === hex) || null;
    }
}
