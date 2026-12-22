// The sidebar's right-click menu: Open, Open in Control center (when the section has a page there) and Reset with an undo toast.
import QtQuick
import qs.services.island
import qs.services.state
import qs.ui

// The Storybook's menus.js `sideItems`. The menu fills the frame so a click
// anywhere outside closes it; the app's keys take focus back on close.
Item {
    id: menu

    // The Settings app's activity (sections, deck) and its frame (toast, keys).
    required property var app
    required property var frame

    readonly property SectionReset resets: SectionReset {}

    function popup(id, item, x, y) {
        const section = app.all.find(s => s.id === id);
        if (!section)
            return;
        const at = item.mapToItem(menu, x, y);
        const list = [
            {
                header: section.title
            },
            {
                text: qsTr("Open"),
                glyph: Theme.glyph.openInNew,
                action: () => app.go(id)
            }
        ];
        if (section.control)
            list.push({
                text: qsTr("Open in Control center"),
                glyph: Theme.glyph.tune,
                action: () => ControlCenter.open(app.deck, section.control)
            });
        if (resets.can(id))
            list.push({
                separator: true
            }, {
                text: qsTr("Reset %1 settings").arg(section.title),
                danger: true,
                glyph: Theme.glyph.undo,
                action: () => menu.reset(id, section.title)
            });
        popupMenu.popup(at.x, at.y, list);
    }

    function reset(id, title) {
        const before = resets.snapshot(id);
        resets.reset(id);
        frame.toast(qsTr("%1 settings reset").arg(title), qsTr("Undo"), () => resets.restore(id, before));
    }

    anchors.fill: parent

    ContextMenu {
        id: popupMenu

        panelWidth: 230
        onClosed: menu.frame.keys.forceActiveFocus()
    }
}
