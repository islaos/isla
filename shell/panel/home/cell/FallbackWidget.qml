// The S and Wide forms of a glance that draws no widget of its own: its hub view or mini, its name and hubText().
import QtQuick
import qs.glances.parts
import qs.services.state

Item {
    id: widget

    property string size: "Wide" // i18n: not text
    property var def: null
    property var entry: null
    property var deck: null
    property string screenName
    property bool live: false
    readonly property bool small: size === "S"
    readonly property string words: !small && live ? def.hubText(entry) : ""

    Label {
        x: widget.small ? 6 : 12
        y: widget.small ? 45 : 9
        width: parent.width - 2 * x
        horizontalAlignment: widget.small ? Text.AlignHCenter : Text.AlignLeft
        elide: Text.ElideRight
        size: 11
        color: Theme.inkDim
        text: widget.def ? widget.def.label : ""
        textFormat: Text.PlainText
    }

    GlanceMini {
        id: mini

        x: widget.small ? Math.round((parent.width - width) / 2) : 12
        y: widget.small ? 8 : 24
        room: widget.small ? parent.width - 12 : parent.width - 24
        def: widget.def
        entry: widget.entry
        deck: widget.deck
        screenName: widget.screenName
        live: widget.live
    }

    Label {
        x: mini.x + mini.width + 6
        anchors.verticalCenter: mini.verticalCenter
        width: parent.width - x - 10
        visible: widget.words !== "" && width > 16
        elide: Text.ElideRight
        size: 13
        bold: true
        text: widget.words
        textFormat: Text.PlainText
    }
}
