// An HTML message on a white sheet: a WebEngineView with JavaScript off and a CSP, links handed to the system, zoomed to fit the width and as tall as the page.
import QtQuick
import QtWebEngine
import qs.services.state
import "html-doc.js" as Doc

// Newsletters are designed for a white page, so the sheet stays white in
// both themes. The page never navigates: its one load is the message
// (loadHtml, a data: URL); a clicked link goes to `linkActivated`, any
// other navigation is dropped. Up to `maxHeight` the view is as tall as
// the page and the wheel scrolls the reader (`flick`); a longer page
// scrolls itself.
Rectangle {
    id: sheet

    required property string html
    required property WebEngineProfile profile
    // Remote images allowed (Show images).
    property bool images: false
    property Flickable flick: null
    property real maxHeight: 4000
    // Layout px of the page at its zoom.
    property real pageHeight: 0
    readonly property real pad: 6
    // What the page shows (images flag and html): a reload with the same is skipped.
    property string loadedKey: ""

    signal linkActivated(string url)

    function load() {
        const key = sheet.images + ":" + sheet.html;
        if (key === sheet.loadedKey)
            return;
        sheet.loadedKey = key;
        web.zoomFactor = 1;
        sheet.pageHeight = 0;
        web.loadHtml(Doc.wrap(sheet.html, sheet.images), "about:blank");
    }

    // Wider pages zoom out to the sheet (never under 50%); the height follows the page.
    function fit() {
        const size = web.contentsSize;
        if (size.width > web.width + 2 && web.zoomFactor > 0.5) {
            web.zoomFactor = Math.max(0.5, web.zoomFactor * web.width / size.width);
            return;
        }
        sheet.pageHeight = size.height / Theme.ui;
    }

    implicitHeight: Math.max(48, Math.min(pageHeight, maxHeight)) + 2 * pad
    radius: 14
    color: "#ffffff"

    // Show images comes back as new html (the remote sources kept), loaded
    // with the images flag already set: only the html reloads the page.
    onHtmlChanged: Qt.callLater(load)

    WebEngineView {
        id: web

        x: sheet.pad
        y: sheet.pad
        // Drawn in the screen's own pixels like AppWebView: sized up by
        // the interface size, then scaled back.
        width: (sheet.width - 2 * sheet.pad) * Theme.ui
        height: (sheet.height - 2 * sheet.pad) * Theme.ui
        scale: 1 / Theme.ui
        transformOrigin: Item.TopLeft
        profile: sheet.profile
        backgroundColor: "#ffffff"
        activeFocusOnPress: false
        settings.javascriptEnabled: false
        settings.javascriptCanOpenWindows: false
        settings.javascriptCanAccessClipboard: false
        settings.localStorageEnabled: false
        settings.pluginsEnabled: false
        settings.webGLEnabled: false
        settings.localContentCanAccessRemoteUrls: false
        settings.localContentCanAccessFileUrls: false
        settings.navigateOnDropEnabled: false
        settings.focusOnNavigationEnabled: false
        settings.autoLoadIconsForPage: false

        onContentsSizeChanged: sheet.fit()
        onZoomFactorChanged: Qt.callLater(sheet.fit)
        onNavigationRequested: request => {
            const url = String(request.url);
            if (url.startsWith("data:") && request.navigationType !== WebEngineNavigationRequest.LinkClickedNavigation)
                return;
            request.reject();
            if (request.navigationType === WebEngineNavigationRequest.LinkClickedNavigation && Doc.opensOutside(url))
                sheet.linkActivated(url);
        }
        onNewWindowRequested: request => {
            const url = String(request.requestedUrl);
            if (Doc.opensOutside(url) && request.userInitiated)
                sheet.linkActivated(url);
        }
        // The engine's own menu (Save page, View source) never shows.
        onContextMenuRequested: request => request.accepted = true
        Component.onCompleted: sheet.load()
    }

    // The wheel scrolls the reader while the whole page shows; clicks and
    // drags (links, selection) reach the page.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        enabled: sheet.pageHeight <= sheet.maxHeight && sheet.flick !== null
        onWheel: wheel => {
            const f = sheet.flick;
            const step = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.angleDelta.y / 120 * 72;
            f.contentY = Math.max(0, Math.min(f.contentHeight - f.height, f.contentY - step));
        }
    }

    // Selected text for Ctrl+C.
    function copy() {
        web.triggerWebAction(WebEngineView.Copy);
    }
}
