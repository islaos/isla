pragma ComponentBehavior: Bound

// Creates and tears down a web app's profile and page view.
import QtQuick
import QtWebEngine
import qs.apps.files
import qs.apps.web
import qs.services.core

// `app` is the WebApp. Nothing of Chromium runs before the first `attach`:
// completing a profile starts its processes, so even the profile is made
// there. `quit` drops the page with its renderer but keeps the profile.
QtObject {
    id: root

    required property var app

    function attach(frame) {
        // The picker needs the core; starting it with the page means it is
        // ready by the first attachment.
        Files.start();
        if (app.profile === null) {
            const profile = (prototype.createObject(app) as WebEngineProfilePrototype).instance();
            app.profile = profile;
            profile.httpUserAgent = app.adjustUserAgent(WebPage.chromeUserAgent(profile.httpUserAgent));
            WebPage.checkSpelling(profile);
            profile.presentNotification.connect(app.present);
            profile.downloadRequested.connect(download => download.accept());
            if (app.notifies)
                grantNotifications();
        }
        if (app.view === null)
            app.view = viewComponent.createObject(frame, {
                app: app
            });
        else if (app.view.parent !== frame)
            app.view.parent = frame;
        return app.view;
    }

    // Quit: the page goes away with its renderer (most of the app's memory).
    // The profile stays, so the next open is signed in.
    // Run when the app stops running (below).
    function quit() {
        app.view.destroy();
        app.view = null;
        app.failed = false;
    }

    // Sites ask for notifications from banners and dialogs of their own
    // (which the injected styles hide) and drop every message banner while
    // Notification.permission is not "granted". So the app's origin is
    // granted up front, before the page loads.
    function grantNotifications() {
        const permission = app.profile.queryPermission(app.home, WebEnginePermission.PermissionType.Notifications);
        if (permission.state !== WebEnginePermission.State.Granted)
            permission.grant();
    }

    property Connections running: Connections {
        target: root.app

        function onRunningChanged() {
            if (!root.app.running && root.app.view !== null) {
                root.app.files.answerPick(null);
                root.quit();
                root.app.stopped();
            }
        }
    }

    property Component prototype: Component {
        WebEngineProfilePrototype {
            storageName: root.app.appId
            persistentStoragePath: root.app.dataDir
            cachePath: root.app.cacheDir
            httpCacheType: WebEngineProfile.DiskHttpCache
            persistentCookiesPolicy: WebEngineProfile.ForcePersistentCookies
            persistentPermissionsPolicy: WebEngineProfile.StoreOnDisk
        }
    }

    property Component viewComponent: Component {
        AppWebView {}
    }
}
