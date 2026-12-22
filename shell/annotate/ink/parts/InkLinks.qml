// Annotate's layer wiring: Freeze takes or drops the screen copy, a tool change commits the text, Undo, and the output requests.
import QtQuick
import qs.services.annotate

Item {
    id: root

    required property bool fileMode
    required property var snap
    required property var entry
    required property var canvas
    required property var output

    // A Connections as the file's root type ran its handlers without
    // this file's ids in scope ("root is not defined"), so nothing was
    // ever saved or copied: it lives one level down.
    Connections {
        target: Annotate

        function onFrozenChanged() {
            if (root.fileMode || Annotate.phase !== "drawing")
                return;
            if (!Annotate.frozen)
                root.snap.drop();
            else
                root.snap.take(ok => {
                    if (!ok)
                        Annotate.frozen = false;
                });
        }

        function onToolChanged() {
            root.entry.commit();
        }

        function onUndoAsked() {
            if (root.entry.active)
                root.entry.cancel();
            else
                root.canvas.undo();
        }

        function onOutputAsked(kind, area) {
            root.entry.commit();
            root.output.run(kind, area);
        }
    }
}
