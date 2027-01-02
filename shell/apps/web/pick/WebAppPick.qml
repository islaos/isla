// The web apps' file picker under the pill: the bud for the web view on screen, its pick request and the answer.
import QtQuick
import qs.apps.files.picker
import qs.apps.web
import qs.ui

// The web apps' file picker (WhatsApp's, Slack's, Discord's, Telegram's):
// a second body budding under the pill while the page on screen waits for
// files (its pickRequest). IslaWindow hangs it from the island's surface,
// so the focus grab and the input mask cover it too, and draws it before
// the pill so the neck tucks under its edge.
PickBud {
    id: pick

    required property IslaShape shape
    // The island's web views (WebAppView); the first sizes the tray while
    // none is on screen.
    required property list<WebAppView> views

    // The web view on screen and its page, or null.
    readonly property WebAppView host: Array.from(views).find(v => v.shown) ?? null
    readonly property WebApp page: host ? host.app : null
    readonly property WebAppView sizer: host ?? views[0]

    open: page !== null && page.files.pickRequest !== null
    x: shape.x + shape.shoulder + Math.round((shape.bodyWidth - width) / 2)
    y: shape.bodyHeight
    width: sizer.implicitWidth
    trayHeight: Math.round(232 * sizer.factor)
    tray.request: page ? page.files.pickRequest : null
    tray.multiple: page ? page.files.pickMultiple : true
    tray.factor: sizer.factor
    tray.previewHost: sizer

    Connections {
        target: pick.tray

        function onAnswered(paths) {
            if (pick.page)
                pick.page.files.answerPick(paths);
        }
    }
}
