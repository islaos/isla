// The clipboard row's right-click menu: paste, copy again, Forget last in danger.
import QtQuick
import qs.services.state
import qs.ui

QtObject {
    // The ContextMenu items; each acts on the row first (`pick`), then
    // pastes (`paste`), copies again (`copy`) or forgets it (`forget`).
    function items(pick, paste, copy, forget) {
        return [
            {
                text: qsTr("Paste"),
                glyph: Theme.glyph.clipboard,
                shortcut: "Enter", // i18n: not text
                action: () => {
                    pick();
                    paste();
                }
            },
            {
                text: qsTr("Copy again"),
                glyph: Theme.glyph.copy,
                action: () => {
                    pick();
                    copy();
                }
            },
            {
                separator: true
            },
            {
                text: qsTr("Forget"),
                glyph: Theme.glyph.deleteOutline,
                danger: true,
                shortcut: "Delete", // i18n: not text
                action: () => {
                    pick();
                    forget();
                }
            }
        ];
    }
}
