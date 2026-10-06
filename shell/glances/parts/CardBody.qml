// A glance card's layout: the mock's .x-view column (padding 14 12 12, 10 between sections) that sizes the card.
import QtQuick
import qs.glances.kit

// Sections (parts/Section) go inside; the card's implicit height follows
// them. `topPadding` is the top padding (the agenda uses 16).
GlanceCard {
    id: card

    property real topPadding: 14
    default property alias sections: column.data

    implicitHeight: column.implicitHeight + topPadding + 12

    Column {
        id: column

        x: 12
        y: card.topPadding
        width: card.width - 24
        spacing: 10
    }
}
