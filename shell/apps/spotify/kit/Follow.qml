pragma Singleton

// Isla.Playback's ProgressEdge for the position bars (native/Edge.qml, compiled by URL once): a bar's fill and knob anchor to it and move in C++.
import QtQuick
import Quickshell

// Nothing in the bars imports Isla.Playback: a shell without the module
// still loads, and its bars keep their own edges, which move only with
// the polled position (PlaybackState logs why).
Singleton {
    id: follow

    readonly property Component edgeType: Qt.createComponent(Qt.resolvedUrl("native/Edge.qml"), Component.PreferSynchronous, follow)

    // A ProgressEdge on `parent` for Spotify's `clock`, with `props`
    // (active, minimum, rounded, as bindings where they change); null
    // without the clock or the module.
    function edge(parent: Item, clock: var, props: var): Item {
        if (!clock || edgeType.status !== Component.Ready)
            return null;
        return edgeType.createObject(parent, Object.assign({
            clock: clock
        }, props)) as Item;
    }
}
