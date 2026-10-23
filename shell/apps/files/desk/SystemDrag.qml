// A Desk drag that left the island, as a Wayland drag other apps can take: file URIs and paths, copy or link only.
import QtQuick

// Lives in the drag proxy, so the system drag starts where the chip was.
// Its icon is the chip itself, grabbed when the Desk drag starts. The
// private "isla-files" format keeps the Desk's own DropAreas taking the
// drag if it comes back.
Item {
    id: sys

    // The Desk's drag state (DeskDnd).
    required property var dnd
    // The chip to show under the pointer.
    required property Item chip

    property url icon

    width: 1
    height: 1
    Drag.dragType: Drag.Automatic
    Drag.active: dnd.outside
    Drag.supportedActions: Qt.CopyAction | Qt.LinkAction
    Drag.proposedAction: Qt.CopyAction
    Drag.imageSource: icon
    Drag.hotSpot.x: 14
    Drag.hotSpot.y: 14
    Drag.mimeData: dnd.outside ? sys.mimeFor(dnd.paths) : ({})
    Drag.onDragFinished: dnd.ended()

    function uriFor(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    // Space separated and single quoted where needed, so a drop on a
    // terminal types arguments, never a command. A quote or a backslash
    // goes outside the quotes, escaped: inside single quotes fish reads
    // both as escapes, POSIX shells neither, and outside they agree.
    function quoted(path) {
        if (/^[A-Za-z0-9_@%+=:,.\/-]+$/.test(path))
            return path;
        return "'" + path.replace(/['\\]/g, c => "'\\" + c + "'") + "'";
    }

    // A path with a control character (a newline, Ctrl-U, Esc) stays out of
    // the text: a terminal without bracketed paste would act on it. The
    // URI list still carries it, percent encoded.
    function plainText(paths) {
        return paths.filter(p => !/[\x00-\x1f\x7f]/.test(p)).map(quoted).join(" ");
    }

    function mimeFor(paths) {
        const mime = {
            "text/uri-list": paths.map(uriFor).join("\r\n") + "\r\n",
            "isla-files": "1"
        };
        const text = plainText(paths);
        if (text !== "")
            mime["text/plain"] = text;
        return mime;
    }

    Connections {
        target: sys.dnd

        // The icon clears first: the old one's size would be requested of
        // the new grab, which Qt warns about.
        function onActiveChanged() {
            if (!sys.dnd.active)
                return;
            sys.icon = "";
            sys.chip.grabToImage(result => sys.icon = result.url);
        }
    }
}
