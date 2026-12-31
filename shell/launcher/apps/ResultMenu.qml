// The launcher result's right-click menu: its name, what Enter does, and Pin to the hub for an app the hub lacks.
import QtQuick
import qs.services.state
import qs.ui

QtObject {
    // The ContextMenu items for `result`; `open` is what Enter does.
    function items(result, open) {
        const plain = qsTrId("launcher.resultMenu.open");
        const word = result.system ? plain : result.app && result.app.desktopEntry === "" ? qsTrId("launcher.resultMenu.openInTheIsland") : result.open ? qsTrId("launcher.resultMenu.switchToWindow") : plain;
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
                text: qsTrId("launcher.resultMenu.pinToTheHub"),
                glyph: Theme.glyph.pin,
                action: () => IslaState.setHubApp(result.app.name, true)
            });
        return list;
    }
}
