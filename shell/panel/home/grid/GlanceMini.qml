// A glance's small view inside a widget: its `hub`, else its `mini`, else its glyph in the accent.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: holder

    property var def: null
    property var entry: null
    property var deck: null
    property string screenName
    property bool live: false
    property real room: 0
    readonly property Component source: def ? def.hub ?? def.mini : null

    function bind(it) {
        if ("deck" in it)
            it.deck = holder.deck;
        if ("entry" in it)
            it.entry = Qt.binding(() => holder.entry);
        if ("screenName" in it)
            it.screenName = holder.screenName;
        it.height = 32;
        it.width = Qt.binding(() => Math.min(it.implicitWidth, holder.room));
    }

    width: source ? loader.width : glyph.width
    height: 32
    clip: true

    Loader {
        id: loader

        height: 32
        active: holder.live
        sourceComponent: holder.source
        onLoaded: holder.bind(item)
    }

    Glyph {
        id: glyph

        anchors.verticalCenter: parent.verticalCenter
        visible: holder.source === null
        size: 18
        text: holder.def ? holder.def.glyph : ""
        color: Theme.accent
    }
}
