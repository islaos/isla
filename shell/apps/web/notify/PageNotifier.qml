pragma ComponentBehavior: Bound

// A web app's page notifications as the island's: notify-send with the app's entry, the quiet hint and the sender's picture.
import QtQuick
import QtWebEngine
import Quickshell
import Quickshell.Io

// Each page notification becomes a banner and a history entry through
// org.freedesktop.Notifications, whose click opens the app and what the
// notification came from. The desktop-entry hint names Isla's own app, so
// a click opens it rather than raising a desktop client's window.
//
// The sender's picture: QtWebEngine keeps the notification's icon to
// itself (no QML accessor), so `recorder`, run in the page from its first
// frame, remembers the icon URL each notification was made with; `present`
// asks the page for it, keeps the image under `cacheDir` and passes it as
// the image-path hint (a file: URL is a picture to the island's server).
// Pages whose icons are not https URLs banner with the app's icon.
//
// What a reply answers: a page with a reply script (window.__islaReply,
// see SlackReply) names the notification's target from its tag; the
// target rides along as the x-isla-reply hint, which NotificationCenter
// hands back to the app's replier with the text.
Scope {
    id: root

    property string appId
    property string appName
    property string cacheDir
    property WebEngineView view: null

    // Run in the page before its own scripts: wraps Notification and
    // showNotification to remember the last notifications' icons.
    readonly property string recorder: `(() => {
    if (window.__islaNotificationIcon)
        return;
    const made = [];
    const remember = (title, options) => {
        try {
            if (options && options.icon)
                made.push({ title: String(title), body: String(options.body || ""), icon: new URL(options.icon, location.href).href });
        } catch (e) {
            return;
        }
        made.splice(0, made.length - 20);
    };
    const Native = window.Notification;
    if (Native)
        window.Notification = new Proxy(Native, {
            construct(target, args) {
                remember(args[0], args[1]);
                return Reflect.construct(target, args);
            },
            get: (target, key) => Reflect.get(target, key)
        });
    const registration = window.ServiceWorkerRegistration && ServiceWorkerRegistration.prototype;
    if (registration && registration.showNotification) {
        const show = registration.showNotification;
        registration.showNotification = function (title, options) {
            remember(title, options);
            return show.call(this, title, options);
        };
    }
    window.__islaNotificationIcon = (title, body) => {
        const hit = made.findLast(n => n.title === title && n.body === body);
        return hit ? hit.icon : "";
    };
})();`

    // The banner was clicked: the app opens its view (the page then
    // follows the notification's own click).
    signal activated

    // `quiet` skips the banner (history only).
    function present(notification, quiet) {
        const command = ["notify-send", "--app-name=" + appName, "--hint=string:desktop-entry:isla-" + appId, "--action=default=Open"];
        if (quiet)
            command.push("--hint=boolean:x-isla-quiet:true");
        const send = found => {
            const reply = String(found.reply || "");
            const icon = String(found.icon || "");
            sender.createObject(root, {
                notification: notification,
                base: reply === "" ? command : command.concat(["--hint=string:x-isla-reply:" + reply]),
                picture: /^https:\/\//.test(icon) ? icon : ""
            });
        };
        if (view === null)
            send({});
        else
            view.runJavaScript(`({
                icon: window.__islaNotificationIcon ? window.__islaNotificationIcon(${JSON.stringify(notification.title)}, ${JSON.stringify(notification.message)}) : "",
                reply: window.__islaReply ? window.__islaReply.target(${JSON.stringify(notification.tag)}) : ""
            })`, result => send(result || {}));
        notification.show();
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

    // One notification: its picture (kept from before, or fetched and
    // kept), then notify-send, which prints the action's name when it is
    // invoked and exits once the notification is closed either way.
    Component {
        id: sender

        Process {
            id: process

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
                    file.path = root.pictureFile(picture);
            }

            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "default" && process.notification) {
                        root.activated();
                        process.notification.click();
                    }
                    process.destroy();
                }
            }
        }
    }
}
