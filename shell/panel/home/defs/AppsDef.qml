// Home's apps widget: the island's own apps, a widget only (never in the pill).
import QtQuick
import qs.glances.kit
import qs.panel.home.widgets
import qs.services.state

GlanceDef {
    name: "apps" // i18n: not text
    label: qsTr("Apps")
    glyph: String.fromCodePoint(0xF003B)
    sizes: ["S", "Wide", "Large"] // i18n: not text
    wideColumns: 4
    widget: Component {
        AppsWidget {}
    }
}
