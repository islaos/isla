// The reader's off-the-record web profile for HTML bodies, made with the first one.
import QtQuick
import QtWebEngine

// `get` is kept in a closure, so the bindings that ask for it never depend
// on (and loop through) a property it writes. No storage name: off the
// record, nothing written to disk.
QtObject {
    id: root

    readonly property var get: {
        let made = null;
        return () => {
            if (made === null)
                made = (prototype.createObject(root) as WebEngineProfilePrototype).instance();
            return made;
        };
    }

    property Component prototype: Component {
        WebEngineProfilePrototype {}
    }
}
