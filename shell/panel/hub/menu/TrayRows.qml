// The rows of a tray icon's right-click menu (see HubMenu.showTrayItem).
import QtQuick
import qs.services.state
import qs.ui

QtObject {
    // `item` the tray item, `row` the TrayRow that asked, `quit` its TrayQuit.
    function list(item, row, quit) {
        const rows = [
            {
                header: item.tooltipTitle || item.title || item.id
            },
            {
                text: "Open",
                glyph: Theme.glyph.openInNew,
                action: () => row.open(item)
            }
        ];
        if (item.hasMenu)
            rows.push({
                text: "App menu",
                glyph: Theme.glyph.dotsCircle,
                action: () => row.showMenuRequested(item)
            });
        rows.push({
            separator: true
        }, {
            text: "Quit",
            glyph: Theme.glyph.close,
            danger: true,
            enabled: quit.canQuit,
            action: () => quit.quit()
        });
        return rows;
    }
}
