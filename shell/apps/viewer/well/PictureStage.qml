pragma ComponentBehavior: Bound

// Isla Viewer's pictures in the well: the zoom and pan port with three ViewImage slots (the previous, current and next pictures decoded ahead, only the current one shown), and the fitted picture's rounded corners.
import QtQuick
import qs.apps.viewer
import qs.apps.viewer.native
import qs.apps.viewer.parts
import qs.services.state
import "../media.js" as Media

// Slot s holds the folder's entry j with j mod 3 == s among index - 1,
// index and index + 1, so paging one step keeps two slots as they are
// and gives one a new source: the picture paged to is already decoded.
// A video entry leaves its slot empty (VideoStage plays it). The port
// (ViewPort) owns the current slot's geometry and its input; the other
// two fill the port at opacity 0, so their textures are uploaded ahead
// and they never play (`playing` false). A new current picture starts
// at fit (reset()). `picture` is the current ViewImage, or null. The
// slots read Viewer.listing, the list and the index published together.
Item {
    id: stage

    readonly property var port: portLoader.item
    readonly property int slot: ((Viewer.listing.index % 3) + 3) % 3
    readonly property var picture: Viewer.video || slots.count < 3 ? null : ((slots.itemAt(slot) as Loader)?.item ?? null)

    function sourceOf(s) {
        const list = Viewer.listing.entries;
        for (let d = -1; d <= 1; d++) {
            const j = Viewer.listing.index + d;
            if (((j % 3) + 3) % 3 !== s || j < 0 || j >= list.length)
                continue;
            const entry = list[j];
            return Media.isVideo(entry) ? "" : entry.path;
        }
        return "";
    }

    Connections {
        target: Viewer

        function onPathChanged() {
            stage.port?.reset();
        }
    }

    Loader {
        id: portLoader

        anchors.fill: parent
        visible: !Viewer.video
        active: ViewerKit.ok
        sourceComponent: ViewerKit.port
    }

    Binding {
        target: stage.port
        when: stage.port !== null
        property: "maxZoom"
        value: 8
    }
    Binding {
        target: stage.port
        when: stage.port !== null && stage.picture !== null
        property: "content"
        value: stage.picture
    }
    Binding {
        target: stage.port
        when: stage.port !== null && stage.picture !== null
        property: "contentWidth"
        value: stage.picture?.imageWidth ?? 0
    }
    Binding {
        target: stage.port
        when: stage.port !== null && stage.picture !== null
        property: "contentHeight"
        value: stage.picture?.imageHeight ?? 0
    }

    // The slots live in one host under the port, so the Repeater's
    // delegates stay siblings (the port moves the current one in C++).
    Item {
        parent: stage.port
        width: stage.port?.width ?? 0
        height: stage.port?.height ?? 0

        Repeater {
            id: slots

            model: stage.port !== null ? 3 : 0

            delegate: Loader {
                id: slotLoader

                required property int index
                readonly property bool current: index === stage.slot && !Viewer.video

                sourceComponent: ViewerKit.image

                Binding {
                    target: slotLoader.item
                    when: slotLoader.item !== null
                    property: "source"
                    value: stage.sourceOf(slotLoader.index)
                }
                Binding {
                    target: slotLoader.item
                    when: slotLoader.item !== null
                    property: "playing"
                    value: slotLoader.current && Viewer.screen !== ""
                }
                Binding {
                    target: slotLoader.item
                    when: slotLoader.item !== null
                    property: "opacity"
                    value: slotLoader.current ? 1 : 0
                }
                // Ahead of its turn a slot fills the port (the port sizes the
                // current one); none is restored when it turns current.
                Binding {
                    target: slotLoader.item
                    when: slotLoader.item !== null && !slotLoader.current
                    property: "width"
                    value: stage.width
                    restoreMode: Binding.RestoreNone
                }
                Binding {
                    target: slotLoader.item
                    when: slotLoader.item !== null && !slotLoader.current
                    property: "height"
                    value: stage.height
                    restoreMode: Binding.RestoreNone
                }
            }
        }
    }

    // The fitted picture's 10 radius, on the current slot (which the port
    // moves in C++); zoomed past fit the picture meets the well's edge.
    Item {
        parent: stage.picture ?? stage
        anchors.fill: parent
        visible: stage.picture !== null && stage.port !== null && !stage.port.zoomed

        CornerRing {
            corner: 10
            band: 5
            ground: Theme.raised
        }
    }
}
