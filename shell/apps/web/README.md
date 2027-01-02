# Web apps base

The base shared by the apps that wrap a website.

An app's singleton is a `WebApp`: it sets its address, partials and permissions, and overrides the policy functions (which hosts it owns, which links leave for the browser). Its view is a `WebAppView`.

The page is created the first time it is needed and lives until Quit. Showing it on another monitor moves the same view, so it does not reload and the site does not see a second tab. Keep one page per app.

- File dialogs use the picker of [Isla Files](../files/README.md).

<!-- pages:start -->

## Small folders

- `js/`: Zoom keys and hover scroll bars the apps inject.
- `menu/`: The page's right click menu in the island's look.
- `notify/`: Page notifications as the island's banners, and replies from them.
- `page/`: The page's profile and view, what it asks of the island and the scripts injected into it.
- `pick/`: The file picker shown under the pill for a web page.
- `plugin/`: The plugins' web views as web apps, with the script their pages get.

## Files

- `AppPopup.qml`: A window a web app's page opened for itself (a call, a huddle), floating in the app's profile.
- `AppWebView.qml`: A web app's page: the WebEngineView its WebApp creates once, wired to it, with the mouse's side buttons.
- `FileRequests.qml`: A web page's file dialogs, answered by the island's picker, Isla Files or the desktop's dialog.
- `LoadFailedCard.qml`: A web app's page failed to load (offline, DNS): says so and offers a retry instead of Chromium's error page.
- `PagePalette.qml`: The active theme's tokens as the --isla-* CSS custom properties the web apps' styles read.
- `WebApp.qml`: Base of the island's web app services: one shared page, its profile, injected style and script, and link policy.
- `WebAppView.qml`: Base of the web app activities: the island grows into a window hosting the app's shared page.
- `WebFrame.qml`: The frame a web app's page sits in on one monitor: reveals with the view, sets the page zoom, covers a failed load, draws the page's menu.
- `WebPage.qml`: Page helpers shared by the web apps: URL parts, style injection, the user agent and spell checking.
- `WebSources.qml`: A web app's injected CSS and JS: its partial files, read in order, watched and joined.

<!-- pages:end -->
