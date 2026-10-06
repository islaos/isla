pragma Singleton

// The registry of every glance kind (GlanceDef), by name; each island's Deck composes its carousel from it.
import QtQuick
import Quickshell
import qs.glances.home
import qs.glances.kit

// One GlanceDef per kind, global; adding a glance is one more line in
// `defs`. The Deck reads `available`, `liveRank` and the user's order to
// build each monitor's carousel. Typed QtObject because the linter loses
// `list<GlanceDef>` when it also lints GlanceDef.qml (as IslaState.apps).
Singleton {
    id: root

    readonly property list<QtObject> defs: [
        HomeGlance {}
    ]

    function def(name): GlanceDef {
        for (const d of defs)
            if ((d as GlanceDef).name === name)
                return d as GlanceDef;
        return null;
    }
}
