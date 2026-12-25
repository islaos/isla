// The launcher result's right-click menu: its name, what Enter does, and Pin to the hub for an app the hub lacks.
import QtQuick
import qs.services.state
import qs.ui

QtObject {
    // The ContextMenu items for `result`; `open` is what Enter does.
    function items(result, open) {
        const plain = qsTr("Open", "open the selected result");
        const word = result.system ? plain : result.app && result.app.desktopEntry === "" ? qsTr("Open in the island") : result.open ? qsTr("Switch to window") : plain;
        const list = [
            {
                header: result.name
            },
            {
                text: word,
                glyph: Theme.glyph.enter,
                // i18n: not text
                shortcut: "Enter",
                action: open
            }
        ];
        if (result.app && !IslaState.hubAppList.includes(result.app))
            list.push({
                text: qsTr("Pin to the hub"),
                glyph: Theme.glyph.pin,
                action: () => IslaState.setHubApp(result.app.name, true)
            });
        return list;
    }
}
