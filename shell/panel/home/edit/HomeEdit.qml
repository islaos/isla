// Home's edit mode on one panel: what is selected, the gallery, and every change with its Undo note.
import QtQuick
import qs.notifications.undo
import qs.panel.home
import qs.panel.home.layout
import "../layout/layout.js" as Layout
import "../layout/ops.js" as Ops

QtObject {
    id: edit

    property string screenName
    property bool editing: false
    property bool gallery: false
    // The widget the size chips and the keys act on, "" for none.
    property string selected: ""
    readonly property HomeDrag drag: HomeDrag {
        owner: edit
    }
    readonly property var list: drag.preview ?? HomeLayout.shown
    readonly property var item: list.find(i => i.id === selected) ?? null

    function enter(id) {
        editing = true;
        selected = id ?? "";
    }

    function exit() {
        drag.cancel();
        editing = false;
        gallery = false;
        selected = "";
    }

    function note(text) {
        ToastBus.show(screenName, text, qsTr("Undo"), () => edit.undo());
    }

    function remove(id) {
        const order = Layout.order(HomeLayout.shown);
        const at = order.findIndex(i => i.id === id);
        const next = order[at + 1] ?? order[at - 1];
        HomeLayout.commit(Ops.remove(Widgets.specs, HomeLayout.shown, id));
        selected = editing && next ? next.id : "";
        note(qsTr("%1 removed").arg(Widgets.def(id).label));
    }

    function resize(id, size) {
        HomeLayout.commit(Ops.resize(Widgets.specs, HomeLayout.shown, id, size));
    }

    function cycle(id) {
        const item = HomeLayout.shown.find(i => i.id === id);
        if (item)
            resize(id, Ops.cycle(Widgets.specs[id], item.size));
    }

    function move(id, dx, dy) {
        HomeLayout.commit(Ops.move(Widgets.specs, HomeLayout.shown, id, dx, dy));
    }

    function add(id, size) {
        HomeLayout.commit(Ops.add(Widgets.specs, HomeLayout.shown, id, size));
        gallery = false;
        selected = id;
    }

    function reset() {
        HomeLayout.reset();
        selected = "";
        note(qsTr("Layout reset"));
    }

    function undo() {
        HomeLayout.undo();
        if (!HomeLayout.shown.some(i => i.id === selected))
            selected = "";
    }
}
