// Home's notifications widget: the latest of the history, a widget only (never in the pill).
import QtQuick
import qs.glances.kit
import qs.panel.home.widgets
import qs.services.state

GlanceDef {
    name: "notifications" // i18n: not text
    label: qsTrId("panel.notificationsDef.notifications")
    glyph: Theme.glyph.bell
    sizes: ["S", "Wide", "Large"] // i18n: not text
    wideColumns: 4
    widget: Component {
        NotificationsWidget {}
    }
}
