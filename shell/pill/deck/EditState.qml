// The deck's edit mode: the chips row's working order and hidden set, applied to the island prefs on exit.
import QtQuick
import qs.glances
import qs.services.state

// SPEC 4.6: `on` while the chips row is up (shell/pill/edit draws it).
// `order` and `hidden` are the working copies of IslaState.glanceOrder
// and glanceHidden, one chip per registered static glance (live ones
// rank themselves). Leaving always applies (Esc and a click outside too:
// nothing is lost) and keeps the glance on screen if it is still visible,
// else Início.
QtObject {
    id: edit

    required property var deck

    property bool on: false
    property var order: []
    property var hidden: []

    function enter() {
        if (on)
            return;
        const d = deck;
        d.menu.hide();
        d.close("edit");
        const saved = IslaState.glanceOrder;
        const names = saved.includes("home") ? saved : ["home"].concat(saved);
        order = names.filter(n => {
            const def = Glances.def(n);
            return def !== null && def.liveRank === 0;
        });
        hidden = IslaState.glanceHidden.filter(n => order.includes(n) && n !== "home");
        on = true;
        d.say("Modo de edição: arraste para reordenar, o olho oculta, Pronto aplica");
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
        const was = hidden.includes(name);
        hidden = was ? hidden.filter(n => n !== name) : hidden.concat([name]);
        deck.say(def.label + (was ? " visível" : " oculto"));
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
        const keep = IslaState.glanceHidden.filter(n => !order.includes(n));
        IslaState.setIslandPref("glanceHidden", keep.concat(hidden));
        if (d.indexOf(was) < 0)
            d.jumpTo("home");
        const shown = order.filter(n => !hidden.includes(n)).map(n => Glances.def(n).label);
        d.say("Glances salvos: " + shown.join(", "));
    }
}
