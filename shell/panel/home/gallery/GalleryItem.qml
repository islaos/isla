pragma ComponentBehavior: Bound

// One gallery entry: the widget's name, its size chips, Add, and a live preview at that size.
import QtQuick
import qs.glances.parts
import qs.panel.home
import qs.panel.home.cell
import qs.panel.hub
import qs.services.state
import "../edit/sizes.js" as Sizes
import "../layout/layout.js" as Layout

Item {
    id: entry

    required property var gallery
    required property string modelData
    required property int index

    readonly property var def: Widgets.def(modelData)
    readonly property string size: gallery.sizeOf(modelData)
    readonly property bool added: gallery.on(modelData)
    readonly property var span: Layout.footprint(Widgets.specs[modelData] ?? {}, size)

    height: card.y + card.height + 14

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.line
    }

    Label {
        y: 10
        width: chips.x - 6
        height: 28
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        bold: true
        size: 13
        text: entry.def.label
        textFormat: Text.PlainText
    }

    Row {
        id: chips

        anchors.right: parent.right
        y: 10
        spacing: 6

        Repeater {
            model: Widgets.specs[entry.modelData]?.sizes ?? []

            delegate: PillButton {
                required property string modelData

                size: "sm"
                text: Sizes.name(modelData)
                label: qsTrId("panel.galleryItem.preview").arg(entry.def.label).arg(text)
                tinted: entry.size === modelData
                onClicked: entry.gallery.preview(entry.modelData, modelData)
            }
        }

        PillButton {
            size: "sm"
            enabled: !entry.added
            accent: !entry.added
            opacity: entry.added ? 0.45 : 1
            text: entry.added ? qsTrId("panel.galleryItem.onHome") : qsTrId("panel.galleryItem.add")
            label: entry.added ? qsTrId("panel.galleryItem.isOnHome").arg(entry.def.label) : qsTrId("panel.galleryItem.add2").arg(entry.def.label)
            onClicked: entry.gallery.edit.add(entry.modelData, entry.size)
        }
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        y: 48
        width: entry.span.w * 99 - 8
        height: entry.span.h * 72 - 8
        radius: 18
        color: Theme.raised

        WidgetContent {
            anchors.fill: parent
            enabled: false
            def: entry.def
            size: entry.size
            screenName: entry.gallery.screenName
            live: entry.gallery.visible
        }

        // A preview answers to nothing, hover included.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
        }

        HubRing {
            shown: entry.gallery.current === entry.index
            cornerRadius: 18
        }
    }
}
