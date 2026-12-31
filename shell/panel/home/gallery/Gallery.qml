pragma ComponentBehavior: Bound

// The widget gallery over the whole panel: every widget with a preview, its sizes and Add.
import QtQuick
import qs.panel.home
import qs.panel.home.grid
import qs.services.state
import qs.ui
import qs.glances.parts
import "../layout/layout.js" as Layout

Rectangle {
    id: gallery

    required property var edit
    property string screenName
    // The keys' place: the widget, and its previewed size.
    property int current: -1
    property var sizes: ({})

    // Those not on Home first; the order holds while the gallery is open.
    property var ids: []

    color: Theme.sheet
    radius: 34

    function sizeOf(id) {
        const all = Widgets.specs[id]?.sizes ?? ["S"]; // i18n: not text
        return sizes[id] ?? (all.includes("Wide") ? "Wide" : all[0]); // i18n: not text
    }

    function preview(id, size) {
        sizes = Object.assign({}, sizes, {
            [id]: size
        });
    }

    function on(id) {
        return edit.list.some(i => i.id === id);
    }

    function select(i) {
        current = Math.max(0, Math.min(ids.length - 1, i));
        const row = rows.itemAt(current);
        flick.contentY = Math.max(0, Math.min(row.y, flick.contentHeight - flick.height));
    }

    function handle(event) {
        const id = ids[current];
        if (event.key === Qt.Key_Escape)
            edit.gallery = false;
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down)
            select(current + (event.key === Qt.Key_Down ? 1 : -1));
        else if ((event.key === Qt.Key_Left || event.key === Qt.Key_Right) && id)
            preview(id, Widgets.specs[id].sizes[Math.max(0, Math.min(Widgets.specs[id].sizes.length - 1, Widgets.specs[id].sizes.indexOf(sizeOf(id)) + (event.key === Qt.Key_Right ? 1 : -1)))]);
        else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && id && !on(id))
            edit.add(id, sizeOf(id));
        return true;
    }

    Component.onCompleted: {
        const all = Widgets.ids.filter(id => Widgets.specs[id] !== undefined);
        ids = all.filter(id => !on(id)).concat(all.filter(id => on(id)));
    }

    // One that went away (a plugin turned off) leaves the list too.
    Connections {
        target: Widgets

        function onSpecsChanged() {
            if (gallery.ids.some(id => !Widgets.specs[id]))
                gallery.ids = gallery.ids.filter(id => Widgets.specs[id]);
        }
    }

    MouseArea {
        anchors.fill: parent
    }

    CircleButton {
        x: 16
        y: 14
        diameter: 34
        quiet: true
        label: qsTrId("panel.gallery.backToHome")
        glyph: String.fromCodePoint(0xF004D)
        onClicked: gallery.edit.gallery = false
    }

    Label {
        x: 58
        y: 14
        height: 34
        verticalAlignment: Text.AlignVCenter
        size: 17
        bold: true
        text: qsTrId("panel.gallery.addWidget")
    }

    FadeScroll {
        id: flick

        x: 16
        y: 56
        width: parent.width - 24
        height: parent.height - y - 8
        contentHeight: column.height + 16

        Column {
            id: column

            width: parent.width - 8

            Repeater {
                id: rows

                model: gallery.ids

                delegate: GalleryItem {
                    gallery: gallery
                    width: column.width
                }
            }
        }
    }
}
