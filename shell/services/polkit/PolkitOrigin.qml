// Where a polkit request came from: the nearest window of the asking process and the name of the app, which shows only once isla-system says the window's desktop entry runs that very program.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.core
import "polkit.js" as Words

QtObject {
    id: root

    // The request (Polkit.current), or null.
    required property var request

    readonly property var origin: request ? Words.origin(request.ancestry, Hyprland.toplevels.values) : null
    // The program of the nearest window in the ancestry (the kernel's name
    // for it), or that window's desktop entry's name when isla-system says
    // the entry runs that very program (`entryApp`; a window's class is
    // only the app's own claim).
    property string entryApp: ""
    readonly property string app: entryApp !== "" ? entryApp : origin ? origin.name : ""

    // The origin binding re-runs as windows come and go: resolve again only
    // when it names another process, program or class.
    readonly property string originKey: request && origin ? [request.request, origin.pid, origin.exe, origin.klass].join("\u0000") : ""
    onOriginKeyChanged: resolveOrigin()

    // Asks isla-system whether the origin window's desktop entry runs the
    // origin's own program (full resolved paths); only then its name shows.
    function resolveOrigin() {
        const o = origin;
        entryApp = "";
        const entry = o && o.klass ? DesktopEntries.heuristicLookup(o.klass) : null;
        if (!entry || !entry.command || entry.command.length === 0 || !o.exe)
            return;
        const id = request.request;
        IslaSystem.request("polkitResolve", {
            command: String(entry.command[0]),
            exe: o.exe
        }, (ok, result) => {
            const same = root.request !== null && root.request.request === id && root.origin && root.origin.exe === o.exe;
            if (ok && result.same && same)
                root.entryApp = entry.name;
        });
    }
}
