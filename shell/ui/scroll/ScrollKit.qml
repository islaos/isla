pragma Singleton

// Isla.Scroll's RowWindow and ScrollThumb (native/, compiled by URL once), or their QML stand-ins when the module is missing.
import QtQuick
import Quickshell

// Nothing here imports Isla.Scroll: a shell without the module still loads,
// and long lists follow the scroll in QML bindings instead (one warning).
// Both types follow a Spring's `value` in C++ with no binding per frame.
Singleton {
    id: kit

    readonly property Component windowType: Qt.createComponent(Qt.resolvedUrl("native/Window.qml"), Component.PreferSynchronous, kit)
    readonly property Component thumbType: Qt.createComponent(Qt.resolvedUrl("native/Thumb.qml"), Component.PreferSynchronous, kit)
    readonly property bool ready: windowType.status === Component.Ready && thumbType.status === Component.Ready

    readonly property Component windowFallback: Component {
        WindowFallback {}
    }
    readonly property Component thumbFallback: Component {
        ThumbFallback {}
    }

    // A RowWindow owned by `parent` with `props` (Qt.binding() for the ones
    // that change): tops, keys, source, viewport, buffer, content.
    function window(parent: QtObject, props: var): QtObject {
        return (ready ? windowType : windowFallback).createObject(parent, props);
    }

    // A ScrollThumb on `parent` with `props`: source, range, track and its
    // own x, width and height. It places itself; draw it with a child.
    function thumb(parent: Item, props: var): Item {
        return (ready ? thumbType : thumbFallback).createObject(parent, props) as Item;
    }

    Component.onCompleted: {
        if (!ready)
            console.warn("isla: Isla.Scroll is missing (" + windowType.errorString().trim() + "); long lists follow the scroll in QML"); // i18n: not text
    }
}
