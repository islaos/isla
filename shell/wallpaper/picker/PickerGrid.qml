pragma ComponentBehavior: Bound

// The Wallpaper page's grid: three columns of the source shown (images, shaders, videos or Workshop items) that match the local search, two rows tall and scrolling past them, each tile the kind's own.
import QtQuick
import qs.wallpaper.shader
import qs.wallpaper.video
import qs.ui.scroll
import "find.js" as Find

// HANDOFF "Slice 9": 3 columns 8 apart, two rows tall (GridView: only the
// tiles in view exist and ask for thumbnails). A Workshop item that plays
// is a video tile with the Workshop badge; one that does not is an
// OffTile, never picked. `current` is the still on the target,
// `currentMotion` its moving wallpaper's source ("" for a still);
// `focusIndex` the hub keys' tile, -1 for none. The rows are a ListModel
// of keys kept in step with `all` and the search by removes, inserts and
// moves (find.js): a tile whose entry stays shown keeps its delegate
// across a new query and a new listing alike (a video's native check is
// never run again, nothing is rebuilt). Indexes are the shown ones:
// `entry(i)` is the entry at tile `i`.
GridView {
    id: grid

    // The source's entries, and the search's words ("" for all).
    property var all: []
    property string query: ""
    // "images", "shaders", "videos" or "workshop".
    property string kind: "images"
    property real tileWidth
    property real tileHeight
    property string current
    property string currentMotion
    property bool owner: true
    property int focusIndex: -1
    // One JS object set once and changed in place by find.js: the model's
    // mirror (`rows`, [{key}]) and `all` read once per listing (`list`,
    // find.js prepare()), which a keystroke scans instead of `all`.
    readonly property var mirror: ({
            rows: [],
            list: []
        })
    // key -> entry of the tiles shown. While the model changes it holds the
    // old and new entries, so a tile always reads its own: a new listing
    // never hands it another one, nor a blank, even for a moment.
    property var byKey: ({})

    signal picked(int index)

    function entry(i) {
        const shown = mirror.rows;
        return i >= 0 && i < shown.length ? byKey[shown[i].key] : undefined;
    }

    function filter() {
        const want = Find.wanted(mirror.list, query);
        // Old and new entries while the model changes (a row being removed
        // keeps its own), then only the new.
        byKey = Object.assign({}, byKey, want.byKey);
        Find.sync(rows, mirror, want.rows);
        byKey = want.byKey;
    }

    // A new query shows its first match at the top (an edit at the top of
    // the model leaves the view where it was, mid row).
    function search() {
        filter();
        positionViewAtBeginning();
    }

    function relist() {
        mirror.list = Find.prepare(all);
        filter();
    }

    onAllChanged: relist()
    onQueryChanged: search()
    Component.onCompleted: relist()

    width: parent ? parent.width + 8 : 0
    height: Math.min(Math.ceil(count / 3), 2) * cellHeight - 8
    visible: count > 0
    cellWidth: tileWidth + 8
    cellHeight: tileHeight + 8
    // One row past the view, as Wallhaven's grid, not Qt's 320 px (three
    // rows here): a search builds only the tiles near the view.
    cacheBuffer: cellHeight
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    model: ListModel {
        id: rows
    }

    delegate: Item {
        id: cell

        required property int index
        // The entry's key; the entry is the latest listing's for it.
        required property string key
        readonly property var modelData: grid.byKey[key] ?? ({})
        // The tile's place among those shown.
        readonly property int place: index

        width: grid.cellWidth
        height: grid.cellHeight

        Loader {
            width: grid.tileWidth
            height: grid.tileHeight
            sourceComponent: grid.kind === "shaders" ? shaderTile : grid.kind === "videos" ? videoTile : grid.kind !== "workshop" ? imageTile : cell.modelData.playable ? videoTile : offTile
        }

        Component {
            id: imageTile

            WallpaperTile {
                image: cell.modelData
                selected: grid.owner && grid.currentMotion === "" && cell.modelData.path === grid.current
                focused: grid.focusIndex === cell.place
                available: grid.owner
                onPicked: grid.picked(cell.place)
            }
        }

        Component {
            id: shaderTile

            ShaderTile {
                shader: cell.modelData
                selected: grid.currentMotion === "shader:" + cell.modelData.name
                focused: grid.focusIndex === cell.place
                onPicked: grid.picked(cell.place)
            }
        }

        // A folder's video ({path, name}) or a Workshop item ({path, title}).
        Component {
            id: videoTile

            VideoTile {
                video: grid.kind === "workshop" ? {
                    path: cell.modelData.path,
                    name: cell.modelData.title
                } : cell.modelData
                workshop: grid.kind === "workshop"
                selected: grid.currentMotion === cell.modelData.path
                focused: grid.focusIndex === cell.place
                onPicked: grid.picked(cell.place)
            }
        }

        Component {
            id: offTile

            OffTile {
                item: cell.modelData
                focused: grid.focusIndex === cell.place
            }
        }
    }

    EdgeScroll {}
}
