// The rows of a widget's right-click menu: its sizes, Edit Home and Remove.
import QtQuick
import qs.panel.home
import qs.services.state
import "sizes.js" as Sizes

QtObject {
    function list(edit, item) {
        const def = Widgets.def(item.id);
        const sizes = Widgets.specs[item.id].sizes.map(size => ({
                    text: Sizes.name(size),
                    glyph: String.fromCodePoint(0xF0A6D),
                    checked: size === item.size,
                    action: () => edit.resize(item.id, size)
                }));
        return [
            {
                header: def.label
            },
            ...sizes,
            {
                separator: true
            },
            {
                text: qsTr("Edit Home"),
                glyph: String.fromCodePoint(0xF03EB),
                action: () => edit.enter(item.id)
            },
            {
                text: qsTr("Remove"),
                glyph: String.fromCodePoint(0xF0374),
                action: () => edit.remove(item.id)
            }
        ];
    }
}
