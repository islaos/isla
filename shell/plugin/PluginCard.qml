// A plugin glance's card: its children stack as sections, size it and reveal with it.
import QtQuick
import qs.glances.kit
import qs.ui

GlanceCard {
    id: card

    default property alias sections: column.data

    implicitHeight: column.implicitHeight + 26

    Reveal {
        x: 12
        y: 14
        width: card.width - 24
        height: column.implicitHeight
        shown: card.shown
        delay: 60

        Column {
            id: column

            width: parent.width
            spacing: 10
        }
    }
}
