// One widget's content at a size: the glance's own `widget`, else the S and Wide forms made from its mini.
import QtQuick

Loader {
    id: content

    required property var def
    required property string size
    property var deck: null
    property string screenName
    property bool live: false
    property var menu: null

    readonly property var entry: ({
            key: def.name,
            id: def.name,
            kind: "glance",
            data: null
        })

    // Each property the widget declares follows this one.
    function bind(it) {
        for (const key of ["size", "deck", "screenName", "live", "menu", "def", "entry"])
            if (key in it)
                it[key] = Qt.binding(() => content[key]);
    }

    sourceComponent: def.widget ?? fallback
    onLoaded: bind(item)

    Component {
        id: fallback

        FallbackWidget {}
    }
}
