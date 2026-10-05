// The island body that holds every Activity and picks the one on screen.
import QtQuick

// Every Activity child is a candidate; of those that are `wanted`, the one
// with the highest `priority` is `current`. Typed Item rather than Activity
// because Activity reads this type, and composite types must not cycle.
Item {
    readonly property var activities: Array.from(children).filter(c => c.isActivity === true)
    readonly property Item current: {
        let best = null;
        for (const a of activities)
            if (a.wanted && (best === null || a.priority > best.priority))
                best = a;
        return best;
    }
}
