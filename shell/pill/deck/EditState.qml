// The deck's edit mode: the chips row's working order and pill set, applied to the island prefs on exit.
import QtQuick
import qs.glances
import qs.services.state
import "../../services/i18n/fill.js" as Fill

// SPEC 4.6: `on` while the chips row is up (shell/pill/edit draws it).
// `order` and `pill` are the working copies of IslaState.glanceOrder and
// glancePill, one chip per static glance (IslaState.glanceNames and
// glanceOptional; live ones rank themselves, while they work too). The
// eye moves a glance between the pill and Home only (an optional one
// between the pill and nowhere). Leaving always applies (Esc and a click
// outside too: nothing is lost) and keeps the glance on screen if it is
// still visible, else Home.
QtObject {
    id: edit

    required property var deck

    property bool on: false
    property var order: []
    property var pill: []

    function inPill(name) {
        return name === "home" || pill.includes(name);
    }

    function enter() {
        if (on)
            return;
        const d = deck;
        d.menu.hide();
        d.close("edit");
        const saved = IslaState.glanceOrder;
        const names = saved.includes("home") ? saved : ["home"].concat(saved);
        order = names.filter(n => Glances.def(n) !== null && (IslaState.glanceNames.includes(n) || IslaState.glanceOptional.includes(n)));
        pill = IslaState.glancePill.filter(n => order.includes(n) && n !== "home");
        on = true;
        d.say(qsTr("Edit mode: drag to reorder, the eye puts a glance in the pill or on Home only, Done applies"));
    }

    // Moves the chip `name` to slot `to`; the others close ranks.
    function move(name, to) {
        const list = order.filter(n => n !== name);
        if (list.length === order.length)
            return;
        list.splice(Math.max(0, Math.min(list.length, to)), 0, name);
        order = list;
    }

    function toggle(name) {
        const def = Glances.def(name);
        if (!def || !def.hideable)
            return;
        const was = pill.includes(name);
        pill = was ? pill.filter(n => n !== name) : pill.concat([name]);
        const sentence = !was ? qsTr("%1 shown in pill") : IslaState.glanceOptional.includes(name) ? qsTr("%1 hidden") : qsTr("%1 on Home only");
        deck.say(Fill.fill(sentence, [def.label]));
    }

    // Applies the order (always: Esc applies too) and leaves. Names the
    // chips did not show (no def registered yet) keep their place after.
    function exit(apply) {
        if (!on)
            return;
        on = false;
        if (apply === false)
            return;
        const d = deck;
        const was = d.currentKey;
        const rest = IslaState.glanceOrder.filter(n => !order.includes(n));
        IslaState.setIslandPref("glanceOrder", order.concat(rest));
        const keep = IslaState.glancePill.filter(n => !order.includes(n));
        IslaState.setIslandPref("glancePill", keep.concat(order.filter(n => pill.includes(n))));
        if (d.indexOf(was) < 0)
            d.jumpTo("home");
        const shown = order.filter(n => inPill(n)).map(n => Glances.def(n).label);
        d.say(Fill.fill(qsTr("In the pill: %1"), [shown.join(", ")]));
    }
}
