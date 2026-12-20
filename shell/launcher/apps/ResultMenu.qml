// The launcher result's right-click menu: its name, what Enter does, and Pin to the hub for an app the hub lacks.
import QtQuick
import qs.services.state
import qs.ui

QtObject {
    // The ContextMenu items for `result`; `open` is what Enter does.
    function items(result, open) {
        const word = result.system ? "Open" : result.app && result.app.desktopEntry === "" ? "Open in the island" : result.open ? "Switch to window" : "Open";
        const list = [
            {
                header: result.name
            },
            {
                text: word,
                glyph: Theme.glyph.enter,
                shortcut: "Enter",
                action: open
            }
        ];
        if (result.app && !IslaState.hubAppList.includes(result.app))
            list.push({
                text: "Pin to the hub",
                glyph: Theme.glyph.pin,
                action: () => IslaState.setHubApp(result.app.name, true)
            });
        return list;
    }
}
