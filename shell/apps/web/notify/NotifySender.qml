pragma ComponentBehavior: Bound

// One web page notification on its way out: the sender's picture fetched and kept, then notify-send.
import QtQuick
import QtWebEngine
import Quickshell.Io

// notify-send prints the action's name when it is invoked and exits once
// the notification is closed either way. The picture is kept under
// `cacheDir`, from before or fetched now.
Process {
    id: process

    // The PageNotifier that made it: its `activated` fires on a click.
    required property var notifier
    property string cacheDir

    property WebEngineNotification notification
    property list<string> base
    property string picture
    property bool sent: false
    property FileView file: FileView {
        printErrors: false
        onLoaded: process.send(true)
        onLoadFailed: process.fetch()
        onSaved: process.send(true)
        onSaveFailed: process.send(false)
    }

    // A stable file name for a picture URL (two 32-bit FNV-1a hashes).
    function pictureFile(url) {
        let a = 0x811c9dc5, b = 0x01000193;
        for (let i = 0; i < url.length; i++) {
            a = Math.imul(a ^ url.charCodeAt(i), 0x01000193) >>> 0;
            b = Math.imul(b ^ url.charCodeAt(url.length - 1 - i), 0x811c9dc5) >>> 0;
        }
        return `${cacheDir}/notifications/${a.toString(16)}${b.toString(16)}`;
    }

    function fetch() {
        const request = new XMLHttpRequest();
        request.responseType = "arraybuffer";
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            if (request.status === 200 && request.response)
                file.setData(request.response);
            else
                send(false);
        };
        request.open("GET", picture);
        request.send();
    }

    function send(withPicture) {
        if (sent)
            return;
        sent = true;
        const hint = withPicture ? ["--hint=string:image-path:file://" + file.path] : [];
        command = base.concat(hint, ["--", notification.title, notification.message]);
        running = true;
    }

    Component.onCompleted: {
        if (picture === "")
            send(false);
        else
            file.path = pictureFile(picture);
    }

    stdout: StdioCollector {
        onStreamFinished: {
            if (text.trim() === "default" && process.notification) {
                process.notifier.activated();
                process.notification.click();
            }
            process.destroy();
        }
    }
}
