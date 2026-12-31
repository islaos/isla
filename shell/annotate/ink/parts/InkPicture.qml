// Annotate's image mode: the file annotated, centred and fitted in the room, reporting when it is open.
import QtQuick
import qs.services.annotate

Image {
    id: picture

    property bool fileMode: false
    property size room: Qt.size(0, 0)
    readonly property real fit: sourceSize.width > 0 ? Math.min(1, room.width / sourceSize.width, room.height / sourceSize.height) : 1

    signal opened

    // A file URL for any path, spaces, '#' and '?' included.
    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    x: Math.round((room.width - width) / 2)
    y: Math.round((room.height - height) / 2)
    width: Math.round(sourceSize.width * fit)
    height: Math.round(sourceSize.height * fit)
    visible: fileMode
    source: fileMode ? fileUrl(Annotate.file) : ""
    asynchronous: true
    cache: false
    onStatusChanged: {
        if (status === Image.Ready) {
            opened();
        } else if (status === Image.Error) {
            console.warn("isla: annotate could not open " + Annotate.file); // i18n: not text
            Qt.callLater(Annotate.cancel);
        }
    }
}
