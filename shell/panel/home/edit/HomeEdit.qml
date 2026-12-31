// Home's edit mode on one panel: what is selected, the gallery, and every change with its Undo note.
import QtQuick
import qs.notifications.undo
import qs.panel.home
import qs.panel.home.layout
import "../layout/layout.js" as Layout
import "../layout/ops.js" as Ops
import "../layout/store.js" as Store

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
    // A preview may hold a widget that just went away (media stopping).
    readonly property var list: drag.preview?.filter(i => Layout.dim(Widgets.specs, i)) ?? HomeLayout.shown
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

    // Undo takes back the change it names: `restore` does it when others came after.
    function note(text, restore) {
        const at = HomeLayout.serial;
        ToastBus.show(screenName, text, qsTrId("panel.homeEdit.undo"), () => HomeLayout.serial === at ? edit.undo() : restore());
    }

    // Widgets come and go by themselves (media, a plugin): a drag over the old set would drop the new one.
    readonly property Connections watch: Connections {
        target: HomeLayout

        function onShownChanged() {
            const ids = HomeLayout.shown.map(i => i.id);
            const held = edit.drag.preview;
            if (held && (held.length !== ids.length || held.some(i => !ids.includes(i.id))))
                edit.drag.cancel();
            if (!ids.includes(edit.selected))
                edit.selected = "";
        }
    }

    function remove(id) {
        const order = Layout.order(HomeLayout.shown), gone = order.find(i => i.id === id);
        const at = order.findIndex(i => i.id === id);
        const next = order[at + 1] ?? order[at - 1];
        HomeLayout.commit(Ops.remove(Widgets.specs, HomeLayout.shown, id));
        selected = editing && next ? next.id : "";
        note(qsTrId("panel.homeEdit.removed").arg(Widgets.def(id).label), () => {
            if (!HomeLayout.shown.some(i => i.id === id))
                HomeLayout.commit(Layout.compact(Widgets.specs, HomeLayout.shown.concat(gone), id));
        });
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
        const before = HomeLayout.saved;
        HomeLayout.reset();
        selected = "";
        note(qsTrId("panel.homeEdit.layoutReset"), () => HomeLayout.write(Store.pack(before, [])));
    }

    function undo() {
        HomeLayout.undo();
        if (!HomeLayout.shown.some(i => i.id === selected))
            selected = "";
    }
}
