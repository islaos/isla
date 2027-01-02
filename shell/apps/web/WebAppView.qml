// Base of the web app activities: the island grows into a window hosting the app's shared page.
import QtQuick
import Quickshell
import qs.pill
import qs.services.state

// A web app inside the island (WhatsAppView, SlackView), opened from IPC.
// The pill grows to the app's size on a 1440p monitor, scaled with the
// monitor's logical height but never narrower than `minWidth`. The page
// zoom is that scale times the app's saved zoom (`app.zoom`, Ctrl+= /
// Ctrl+- / Ctrl+0 in the view). Zoom only makes things bigger: the view
// grows with it so the page keeps the same layout width, never a narrower
// page with scroll bars. The page ignores the interface size (Theme.ui,
// AppWebView undoes it): sizes here are the island's 100% pixels, so the
// page's share is divided by it and only the chrome around it grows.
//
// The page itself belongs to the app's singleton: showing this activity
// moves it into this monitor's frame. Esc stays with the page (it closes
// chats, menus and dialogs); the app's key or a click outside the island
// closes the view.
Activity {
    id: view

    required property ShellScreen output
    required property WebApp app

    property int baseWidth
    property int baseHeight
    property int minWidth
    readonly property real factor: Math.max(minWidth / baseWidth, outputHeight / 1440)
    // The monitor's name and size, kept as they were once it goes away
    // (each reads itself), until the island under this view goes too.
    readonly property string outputName: output ? output.name : outputName
    readonly property int outputWidth: output ? output.width : outputWidth
    readonly property int outputHeight: output ? output.height : outputHeight
    // The monitor in the island's pixels.
    readonly property real roomWidth: outputWidth / Theme.ui
    readonly property real roomHeight: outputHeight / Theme.ui
    // Keeps the page's square corners inside the rounded bottom corners
    // (an inset of at least radius * (1 - 1/sqrt 2)).
    readonly property int inset: 10
    // Room left of the page, for what the app puts there (Slack's rail).
    property int railWidth: 0
    // The page's layout width in CSS pixels, the same at every zoom.
    readonly property int pageWidth: baseWidth - 2 * inset
    readonly property int maxWidth: Math.round(roomWidth * 0.9)
    // The window under the view also holds the picker tray; both fit.
    readonly property int maxHeight: Math.round(roomHeight * 0.8)
    // Past the widest view the monitor allows, the zoom stops growing.
    readonly property real zoom: Math.min(factor * app.zoom, (maxWidth - 2 * inset - railWidth) * Theme.ui / pageWidth)
    readonly property int fitWidth: Math.ceil(pageWidth * zoom / Theme.ui) + 2 * inset
    readonly property alias frame: frameItem

    priority: 95
    // While the desktop's file dialog is up (folder uploads, or no
    // isla-files) the panel tucks back into the pill: that dialog is a
    // normal window, under the island's layer, so the open panel would
    // cover it and a click in it would count as outside. Answering it
    // brings the same page back. The island's own picker hangs under the
    // panel instead, so the panel stays.
    keyboard: true
    canKeepOpen: true
    radius: 28
    wanted: app.screen === outputName && app.files.pendingFile === null
    // Still open behind the desktop's file dialog: stays kept open.
    opened: app.screen === outputName
    implicitWidth: fitWidth + railWidth
    // Taller in step; past the monitor's limit the page scrolls vertically
    // inside the app, as it always does.
    implicitHeight: Math.min(maxHeight, Math.round(fitWidth * baseHeight / baseWidth))
    // A click outside the island also cancels the picker.
    onDismissRequested: {
        app.files.answerPick(null);
        app.closeRequested();
    }

    // The picker body under the pill (IslaWindow sets it): it has the
    // keyboard while it is up, and the page gets it back after.
    property Item picker: null
    readonly property bool picking: shown && app.files.pickRequest !== null
    onPickingChanged: {
        if (picking && picker)
            picker.forceActiveFocus();
        else if (shown && app.view !== null)
            app.view.forceActiveFocus();
    }

    onShownChanged: {
        if (shown)
            app.attach(frameItem).forceActiveFocus();
    }
    // Closed (the app's key, another view) with the picker up: the page
    // gets its cancel instead of waiting unseen. Hidden behind the share
    // picker while still open, the picker waits for the view to come back.
    onOpenedChanged: if (!opened)
        app.files.answerPick(null)

    // Running in the background (opened before, not quit): the primary
    // monitor's hidden frame loads the page at startup, so notifications
    // arrive before the first open. It waits for the injected style and
    // script, or the page would load without them.
    readonly property bool preload: app.running && app.sourcesLoaded && outputName === IslaState.primaryScreen
    onPreloadChanged: if (preload && app.view === null)
        app.attach(frameItem)
    Component.onCompleted: if (preload && app.view === null)
        app.attach(frameItem)

    WebFrame {
        id: frameItem

        app: view.app
        webZoom: view.zoom
        shown: view.shown
        x: view.inset + view.railWidth
        y: 4
        width: parent.width - 2 * view.inset - view.railWidth
        height: parent.height - y - view.inset
    }

    // A theme switch restyles the page at once (WebApp.restyle) while the
    // island's colors crossfade: a snapshot of the page as it was covers it
    // and fades out over the same time, so the page crossfades too.
    Connections {
        target: PagePalette

        function onCssChanged() {
            if (view.shown && view.app.view !== null)
                view.app.view.grabToImage(result => {
                    snapshot.source = result.url;
                    snapshotFade.restart();
                });
        }
    }

    Image {
        id: snapshot

        x: frameItem.x
        y: frameItem.y
        width: frameItem.width
        height: frameItem.height
        z: 1
        opacity: 0
        visible: opacity > 0
        cache: false
        smooth: true
    }

    NumberAnimation {
        id: snapshotFade

        target: snapshot
        property: "opacity"
        from: 1
        to: 0
        duration: Theme.reducedMotion ? 140 : 360
        easing.type: Easing.OutCubic
        onFinished: snapshot.source = ""
    }
}
