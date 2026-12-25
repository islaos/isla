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
                // i18n: not text
                shortcut: "Enter",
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
                // i18n: not text
                shortcut: "Delete",
                action: () => {
                    pick();
                    forget();
                }
            }
        ];
    }
}
