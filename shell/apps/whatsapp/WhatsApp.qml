pragma Singleton

// WhatsApp service: the shared WhatsApp Web page, its injected style and script, and page helpers.

import QtQuick
import QtQuick.Dialogs
import QtWebEngine
import Quickshell
import Quickshell.Io
import qs.apps.files
import qs.services.state

// WhatsApp Web for the island: one page shared by every monitor.
//
// The WebEngineView is created the first time a monitor shows WhatsApp
// (`attach`) and lives for the rest of the session; showing it on another
// monitor moves the same view there, so chats never reload on a toggle and
// WhatsApp never sees a second tab. Its profile is persistent: the login,
// cache and granted permissions live in $XDG_DATA_HOME/isla/whatsapp.
//
// Around the page: isla.css restyles it into the island's black with the
// palette from Theme (pushed again live on every theme change) and isla.js
// reshapes it (the folding chat list, the Ctrl+K switcher, recent chats in
// the header, Back and Forward between chats), page notifications go to the
// session's notification daemon (the island itself), attachments open the
// island's picker under the pill (the desktop's file dialog for folders and
// when isla-files is missing), and links leave for the default browser
// instead of navigating inside the pill.
Singleton {
    id: root

    // ISLA_WHATSAPP_URL loads another page in the same view, e.g. a local
    // file to try the file picker or link handling without WhatsApp.
    readonly property url home: Quickshell.env("ISLA_WHATSAPP_URL") || "https://web.whatsapp.com/"
    readonly property string homeHost: hostOf(home)

    readonly property string dataDir: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/isla/whatsapp"
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/isla/whatsapp"

    // The page, once some monitor has shown it, and its profile.
    property WebEngineView view: null
    property WebEngineProfile profile: null
    // What the page loads first instead of `home`: a link opened (openUrl)
    // before the page existed.
    property string startUrl: ""

    // The island palette as the --isla-* custom properties isla.css reads,
    // with the island font as --isla-font. The page is the pill's black, so
    // everything is derived the way the island draws on black: the accent
    // made legible, raised surfaces as ink fills, the outgoing bubble as
    // accent tinted into black.
    readonly property var palette: ({
            "black": "#000000",
            "primary": hex(Theme.accent),
            "on-primary": hex(Theme.onAccent),
            "secondary": over(Theme.accent, 0.34),
            "surface-container": over(Theme.ink, 0.09),
            "surface-container-high": over(Theme.ink, 0.15),
            "on-surface": hex(Theme.ink),
            "on-surface-variant": over(Theme.ink, 0.6),
            "outline": over(Theme.ink, 0.34)
        })
    readonly property string paletteCss: {
        const decls = [];
        for (const [name, value] of Object.entries(palette)) {
            const c = Qt.color(value);
            const rgb = [c.r, c.g, c.b].map(v => Math.round(v * 255)).join(", ");
            decls.push(`--isla-${name}: ${value} !important;`, `--isla-${name}-rgb: ${rgb} !important;`);
        }
        decls.push(`--isla-font: ${JSON.stringify(Theme.font)} !important;`);
        return `html:root { ${decls.join(" ")} }`;
    }
    readonly property string stylesheet: cssFile.loaded ? cssFile.text() : ""
    readonly property string behavior: jsFile.loaded ? jsFile.text() : ""
    readonly property bool sourcesLoaded: cssFile.loaded && jsFile.loaded

    // A file dialog the page asked for, until the user answers it: saves
    // and folder uploads in Isla Files' picker (Files.pickLocal), and any
    // request in the desktop's dialog (GTK portal) while isla-files is
    // unavailable.
    property FileDialogRequest pendingFile: null
    // An open request the island's own picker (files/PickerTray, under
    // the pill) answers. The panel stays open meanwhile.
    property FileDialogRequest pickRequest: null
    readonly property bool pickMultiple: pickRequest !== null && pickRequest.mode === FileDialogRequest.FileModeOpenMultiple
    // The last load of the page failed (offline, DNS); the view offers a
    // retry.
    property bool failed: false

    // Puts the page into `frame`, creating it on the first call. The frame
    // sets `webZoom` so the layout keeps its proportions on every monitor.
    // Nothing of Chromium runs before that: completing a profile starts
    // its processes, so even the profile is made here.
    function attach(frame) {
        // The picker needs the core; starting it with the page means it is
        // ready by the first attachment.
        Files.start();
        if (profile === null) {
            profile = prototype.createObject(root).instance();
            profile.httpUserAgent = chromeUserAgent(profile.httpUserAgent);
            profile.presentNotification.connect(present);
            profile.downloadRequested.connect(download => download.accept());
            grantNotifications();
        }
        if (view === null)
            view = viewComponent.createObject(frame);
        else if (view.parent !== frame)
            view.parent = frame;
        return view;
    }

    function reload() {
        failed = false;
        if (view !== null)
            view.reload();
    }

    function hostOf(url) {
        const m = /^[a-z][a-z0-9+.-]*:\/\/([^/:?#]*)/i.exec(String(url));
        return m ? m[1].toLowerCase() : "";
    }

    function hex(c) {
        const to = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return "#" + to(c.r) + to(c.g) + to(c.b);
    }

    // `c` at `alpha` over black, as an opaque color.
    function over(c, alpha) {
        return hex(Qt.rgba(c.r * alpha, c.g * alpha, c.b * alpha, 1));
    }

    // JS that puts `text` in the <style id=`id`> on <html>, creating it if
    // needed. A <style> rather than inline properties: WhatsApp owns the
    // style attribute of <html> (it writes its splash colors there).
    function styleScript(id, text) {
        return `(() => {
    const put = () => {
        let el = document.getElementById(${JSON.stringify(id)});
        if (!el) {
            el = document.createElement("style");
            el.id = ${JSON.stringify(id)};
            document.documentElement.appendChild(el);
        }
        if (el.textContent !== ${JSON.stringify(text)})
            el.textContent = ${JSON.stringify(text)};
    };
    if (document.documentElement)
        put();
    else
        new MutationObserver((_, observer) => {
            if (document.documentElement) {
                observer.disconnect();
                put();
            }
        }).observe(document, { childList: true });
})();`;
    }

    // isla.js with its saved state in front: whether the chat list is
    // folded lives in IslaState (state.json), because the page's own storage
    // is not flushed reliably when the shell stops.
    function behaviorSource() {
        return behavior === "" ? "" : `window.__islaFolded = ${IslaState.whatsappFolded};\n${behavior}`;
    }

    // Injected into every load: the styles once as the document is created,
    // so the splash is black from the first frame, and again when it is
    // ready in case the page replaced <html>'s children meanwhile; the
    // behavior once it is ready (it waits for the app itself).
    function userScripts() {
        const styles = styleScript("isla-css", stylesheet) + styleScript("isla-colors", paletteCss);
        const scripts = [];
        for (const point of [WebEngineScript.DocumentCreation, WebEngineScript.DocumentReady]) {
            const script = WebEngine.script();
            script.name = point === WebEngineScript.DocumentCreation ? "isla-early" : "isla-ready";
            script.sourceCode = point === WebEngineScript.DocumentReady ? styles + behaviorSource() : styles;
            script.injectionPoint = point;
            script.worldId = WebEngineScript.MainWorld;
            script.runsOnSubFrames = false;
            scripts.push(script);
        }
        return scripts;
    }

    function restyle() {
        if (view === null)
            return;
        view.userScripts.collection = userScripts();
        view.runJavaScript(styleScript("isla-css", stylesheet) + styleScript("isla-colors", paletteCss));
    }

    // isla.js disposes of its previous run, so a changed file applies live.
    function rerunBehavior() {
        if (view === null)
            return;
        view.userScripts.collection = userScripts();
        if (!view.loading && behavior !== "")
            view.runJavaScript(behaviorSource());
    }

    // isla.js reports to the shell through console messages:
    // "isla:folded:1" for the chat list, "isla:quit" from the menu's Quit.
    function pageMessage(message) {
        const m = /^isla:folded:([01])$/.exec(message);
        if (m)
            IslaState.setWhatsappFolded(m[1] === "1");
        else if (message === "isla:quit")
            IslaState.quitWhatsApp();
    }

    // Quit: the page goes away with its renderer (most of WhatsApp's
    // memory). The profile stays, so the next open is logged in.
    readonly property bool running: IslaState.whatsappRunning
    onRunningChanged: {
        if (!running && view !== null) {
            answerPick(null);
            view.destroy();
            view = null;
            failed = false;
            IslaState.whatsappUnread = 0;
        }
    }

    onPaletteCssChanged: restyle()
    onStylesheetChanged: restyle()
    onBehaviorChanged: rerunBehavior()

    // The running page already knows; the next load must too.
    readonly property bool folded: IslaState.whatsappFolded
    onFoldedChanged: {
        if (view !== null)
            view.userScripts.collection = userScripts();
    }

    function openExternally(url) {
        Quickshell.execDetached(["xdg-open", String(url)]);
    }

    function decodeComponent(s) {
        try {
            return decodeURIComponent(s.replace(/\+/g, " "));
        } catch (e) {
            return s;
        }
    }

    // A link's query string as an object of decoded values.
    function queryOf(query) {
        const out = {};
        for (const pair of String(query).split("&")) {
            if (pair === "")
                continue;
            const at = pair.indexOf("=");
            out[decodeComponent(at < 0 ? pair : pair.substring(0, at))] = at < 0 ? "" : decodeComponent(pair.substring(at + 1));
        }
        return out;
    }

    // The WhatsApp Web page for a link the desktop app would take:
    // whatsapp://send?phone=&text=, wa.me/<phone>?text= and
    // api.whatsapp.com/send?phone= open that chat with the text in the
    // composer (never sent); whatsapp://chat?code= and chat.whatsapp.com/
    // <code> ask to join the group. "" opens WhatsApp as it is (a bare
    // whatsapp:// or web.whatsapp.com itself, which would otherwise take
    // the session over in a browser tab); null is a link it has no page
    // for.
    function webUrlOf(link) {
        const s = String(link).trim();
        const send = q => {
            const phone = String(q.phone || "").replace(/\D/g, "");
            const parts = [];
            if (phone !== "")
                parts.push("phone=" + phone);
            if (q.text)
                parts.push("text=" + encodeURIComponent(q.text));
            return "https://web.whatsapp.com/send" + (parts.length > 0 ? "?" + parts.join("&") : "");
        };
        const join = code => /^[A-Za-z0-9]+$/.test(code) ? "https://web.whatsapp.com/accept?code=" + code : null;
        let m = /^whatsapp:(?:\/\/)?([^?#]*)\??([^#]*)/i.exec(s);
        if (m) {
            const action = m[1].replace(/\/+$/, "").toLowerCase();
            const q = queryOf(m[2]);
            if (action === "send")
                return send(q);
            if (action === "chat" && q.code)
                return join(q.code);
            return action === "" || action === "app" ? "" : null;
        }
        m = /^https?:\/\/(?:www\.)?wa\.me\/(\d*)\/?(?:\?([^#]*))?(?:#.*)?$/i.exec(s);
        if (m)
            return send(Object.assign(queryOf(m[2] || ""), { phone: m[1] }));
        m = /^https?:\/\/(?:api|web)\.whatsapp\.com\/send\/?(?:\?([^#]*))?(?:#.*)?$/i.exec(s);
        if (m)
            return send(queryOf(m[1] || ""));
        if (/^https?:\/\/web\.whatsapp\.com\/?(?:[?#].*)?$/i.test(s))
            return "";
        m = /^https?:\/\/chat\.whatsapp\.com\/(?:invite\/)?([A-Za-z0-9]+)\/?(?:[?#].*)?$/i.exec(s);
        return m ? join(m[1]) : null;
    }

    // Opens a link (see webUrlOf) in the view, shown on the focused
    // monitor. False, with nothing opened, for a link it has no page for.
    function openUrl(link) {
        const target = webUrlOf(link);
        if (target === null)
            return false;
        if (target !== "") {
            if (view !== null)
                view.url = target;
            else
                startUrl = target;
        }
        IslaState.openWhatsApp();
        return true;
    }

    // window.open from the page. WhatsApp's own popups (the call window at
    // /call/popout) must stay in this profile and keep their opener: the
    // page renders the call UI into them through that reference, so they
    // get a window of their own here. Anything else is a link for the
    // default browser.
    function openWindow(request) {
        if (hostOf(request.requestedUrl) !== homeHost) {
            openExternally(request.requestedUrl);
            return;
        }
        const geometry = request.requestedGeometry;
        const popup = popupComponent.createObject(root, {
            implicitWidth: geometry.width > 0 ? geometry.width : 420,
            implicitHeight: geometry.height > 0 ? geometry.height : 640
        });
        request.openIn(popup.page);
    }

    // A desktop Chrome user agent for the engine's own Chromium: WhatsApp
    // turns away anything that names QtWebEngine. The major version comes
    // from the engine, so it never claims a Chrome it is not.
    function chromeUserAgent(agent) {
        return agent.replace(/ QtWebEngine\/\S+/, "").replace(/Chrome\/(\d+)[\d.]*/, "Chrome/$1.0.0.0");
    }

    // The page's notifications become the island's: a banner and a history
    // entry through org.freedesktop.Notifications, whose click opens
    // WhatsApp on the focused monitor and the chat it came from. The
    // desktop-entry hint names Isla's own WhatsApp, as Slack's does.
    function present(notification) {
        const sender = notifier.createObject(root, {
            notification: notification,
            command: ["notify-send", "--app-name=WhatsApp", "--hint=string:desktop-entry:isla-whatsapp", "--action=default=Open", "--", notification.title, notification.message]
        });
        sender.running = true;
        notification.show();
    }

    function answerFile(files) {
        const request = pendingFile;
        pendingFile = null;
        if (request === null)
            return;
        if (files === null)
            request.dialogReject();
        else
            request.dialogAccept(files.map(url => decodeURIComponent(String(url).replace(/^file:\/\//, ""))));
    }

    // The island picker's answer: plain paths in pick order, or null.
    function answerPick(paths) {
        const request = pickRequest;
        pickRequest = null;
        if (request === null)
            return;
        if (paths === null)
            request.dialogReject();
        else
            request.dialogAccept(paths);
    }

    // Globs for the MIME types an <input type=file accept=...> names. An
    // unknown type shows every file rather than hide what the page takes.
    readonly property var mimeGlobs: ({
            "image/*": ["*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.heic", "*.avif", "*.bmp"],
            "video/*": ["*.mp4", "*.mkv", "*.webm", "*.mov", "*.3gp"],
            "video/mp4": ["*.mp4"],
            "video/3gpp": ["*.3gp"],
            "video/quicktime": ["*.mov"],
            "audio/*": ["*.mp3", "*.ogg", "*.opus", "*.m4a", "*.wav", "*.aac"]
        })

    function nameFilters(types) {
        const globs = [];
        for (const type of types) {
            if (type.startsWith("."))
                globs.push("*" + type);
            else if (mimeGlobs[type])
                globs.push(...mimeGlobs[type]);
            else
                return [];
        }
        return globs.length > 0 ? [`Supported files (${[...new Set(globs)].join(" ")})`, "All files (*)"] : [];
    }

    // The Files pick (Files.pickLocal) for a save or folder upload `request`
    // of the app on `screen`, which `returnTo` ("whatsapp", "slack") brings
    // back after. A save's suggestion may be a bare name or a full path.
    function localPickSpec(request, screen, returnTo) {
        const save = request.mode === FileDialogRequest.FileModeSave;
        const suggested = save ? String(request.defaultFileName || "") : "";
        const slash = suggested.lastIndexOf("/");
        return {
            "mode": save ? "save" : "open",
            "directory": !save,
            "title": save ? "Save File" : "Upload a Folder",
            "acceptLabel": save ? "" : "Upload",
            "name": slash >= 0 ? suggested.slice(slash + 1) : suggested,
            "folder": slash > 0 ? suggested.slice(0, slash) : "",
            "screen": screen,
            "returnTo": returnTo
        };
    }

    function openFileDialog(request) {
        request.accepted = true;
        if (pendingFile !== null)
            answerFile(null);
        if (pickRequest !== null)
            answerPick(null);
        const open = request.mode === FileDialogRequest.FileModeOpen || request.mode === FileDialogRequest.FileModeOpenMultiple;
        if (open && Files.available) {
            pickRequest = request;
            return;
        }
        pendingFile = request;
        // Saves and folder uploads: Isla Files' own picker, WhatsApp back
        // after it.
        if (Files.available && (request.mode === FileDialogRequest.FileModeSave || request.mode === FileDialogRequest.FileModeUploadFolder)) {
            Files.pickLocal(localPickSpec(request, IslaState.whatsappScreen, "whatsapp"), paths => {
                if (root.pendingFile !== request)
                    return;
                root.pendingFile = null;
                if (paths === null)
                    request.dialogReject();
                else
                    request.dialogAccept(paths);
            });
            return;
        }
        if (request.mode === FileDialogRequest.FileModeUploadFolder) {
            folderDialog.open();
            return;
        }
        fileDialog.fileMode = request.mode === FileDialogRequest.FileModeSave ? FileDialog.SaveFile : request.mode === FileDialogRequest.FileModeOpenMultiple ? FileDialog.OpenFiles : FileDialog.OpenFile;
        fileDialog.nameFilters = nameFilters(request.acceptedMimeTypes);
        // Only a save has a file to suggest; open modes refuse a missing one.
        if (request.mode === FileDialogRequest.FileModeSave && request.defaultFileName)
            fileDialog.selectedFile = "file://" + request.defaultFileName;
        fileDialog.open();
    }

    // Calls and voice notes need the microphone and camera. Granted for the
    // app's own origin only; with the profile's permission store they are
    // asked once per install.
    function answerPermission(permission) {
        const wanted = [WebEnginePermission.PermissionType.Notifications, WebEnginePermission.PermissionType.MediaAudioCapture, WebEnginePermission.PermissionType.MediaVideoCapture, WebEnginePermission.PermissionType.MediaAudioVideoCapture, WebEnginePermission.PermissionType.ClipboardReadWrite];
        if (wanted.includes(permission.permissionType) && hostOf(permission.origin) === homeHost)
            permission.grant();
        else
            permission.deny();
    }

    // WhatsApp asks for notifications only from a one-time opt-in dialog and
    // its "Turn on desktop notifications" butterbar (which isla.css hides
    // with the other notices), and while Notification.permission is not
    // "granted" it drops every message banner. So the app's origin is
    // granted up front, before the page loads.
    function grantNotifications() {
        const permission = profile.queryPermission(home, WebEnginePermission.PermissionType.Notifications);
        if (permission.state !== WebEnginePermission.State.Granted)
            permission.grant();
    }

    Component {
        id: prototype

        WebEngineProfilePrototype {
            storageName: "whatsapp"
            persistentStoragePath: root.dataDir
            cachePath: root.cacheDir
            httpCacheType: WebEngineProfile.DiskHttpCache
            persistentCookiesPolicy: WebEngineProfile.ForcePersistentCookies
            persistentPermissionsPolicy: WebEngineProfile.StoreOnDisk
        }
    }

    Component {
        id: viewComponent

        WebEngineView {
            id: page

            anchors.fill: parent
            zoomFactor: parent && parent.webZoom ? parent.webZoom : 1
            // No white flash before the injected styles land.
            backgroundColor: "#000000"
            profile: root.profile

            onPermissionRequested: permission => root.answerPermission(permission)
            onFileDialogRequested: request => root.openFileDialog(request)
            // target=_blank links and window.open.
            onNewWindowRequested: request => root.openWindow(request)
            // Links that would navigate the pill away from the app.
            onNavigationRequested: request => {
                if (request.isMainFrame && request.navigationType === WebEngineNavigationRequest.LinkClickedNavigation && root.hostOf(request.url) !== root.homeHost) {
                    request.reject();
                    root.openExternally(request.url);
                }
            }
            onFullScreenRequested: request => request.reject()
            // WhatsApp's own console chatter stays out of the shell's log;
            // with a handler connected the engine no longer prints it.
            onJavaScriptConsoleMessage: (level, message, line, source) => root.pageMessage(message)
            // WhatsApp keeps the total of unread chats in the title,
            // "(3) WhatsApp"; the island's WhatsApp button badges it.
            onTitleChanged: {
                const m = /^\((\d+)\)/.exec(title);
                IslaState.whatsappUnread = m ? Number(m[1]) : 0;
            }
            // Aborted loads (-3, a newer navigation took over) are not
            // failures.
            onLoadingChanged: request => {
                if (request.status === WebEngineView.LoadFailedStatus && request.errorCode !== -3)
                    root.failed = true;
                else if (request.status === WebEngineView.LoadSucceededStatus)
                    root.failed = false;
            }

            Component.onCompleted: {
                userScripts.collection = root.userScripts();
                url = root.startUrl || root.home;
                root.startUrl = "";
            }

            // The mouse's side buttons walk isla.js's chat history. The
            // engine never hands them to the page, so a layer over it takes
            // them, and only them: every other button reaches the page.
            Item {
                anchors.fill: parent
                z: 1

                TapHandler {
                    acceptedButtons: Qt.BackButton | Qt.ForwardButton
                    onTapped: (eventPoint, button) => page.runJavaScript(button === Qt.BackButton ? "window.__isla?.back()" : "window.__isla?.forward()")
                }
            }
        }
    }

    // A window WhatsApp opened for itself, as a normal floating window
    // (Hyprland centers it by its title). Gone when the page closes it or
    // the user does.
    Component {
        id: popupComponent

        FloatingWindow {
            id: popup

            property alias page: popupView

            title: "WhatsApp call"
            color: "#000000"
            visible: true
            onVisibleChanged: {
                if (!visible)
                    popup.destroy();
            }

            WebEngineView {
                id: popupView

                anchors.fill: parent
                backgroundColor: "#000000"
                profile: root.profile

                onPermissionRequested: permission => root.answerPermission(permission)
                onNewWindowRequested: request => root.openWindow(request)
                onFullScreenRequested: request => request.accept()
                onJavaScriptConsoleMessage: (level, message, line, source) => {}
                onWindowCloseRequested: popup.visible = false
            }
        }
    }

    FileView {
        id: cssFile

        path: Quickshell.shellPath("apps/whatsapp/web/isla.css")
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: jsFile

        path: Quickshell.shellPath("apps/whatsapp/web/isla.js")
        watchChanges: true
        onFileChanged: reload()
    }

    FileDialog {
        id: fileDialog

        parentWindow: root.view ? root.view.Window.window : null
        onAccepted: root.answerFile(selectedFiles)
        onRejected: root.answerFile(null)
    }

    FolderDialog {
        id: folderDialog

        parentWindow: root.view ? root.view.Window.window : null
        onAccepted: root.answerFile([selectedFolder])
        onRejected: root.answerFile(null)
    }

    Component {
        id: notifier

        Process {
            id: sender

            property WebEngineNotification notification

            // notify-send prints the action's name when it is invoked and
            // exits once the notification is closed either way.
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "default" && sender.notification) {
                        IslaState.openWhatsApp();
                        sender.notification.click();
                    }
                    sender.destroy();
                }
            }
        }
    }
}
