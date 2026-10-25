// The top of a drilled-in page (album, playlist, artist, show, liked songs): cover 96, kind, title, facts, actions.
import QtQuick
import QtQuick.Effects
import qs.apps.spotify
import qs.apps.spotify.browse.results
import qs.services.state

// A 128 tall row: the cover (round for artists, a mosaic or a glyph tile
// for playlists) with a shadow at (8, 12), and at x 120 the kind, the title
// (700 20/26), the facts and the actions: play (the one solid disc), shuffle
// (not for podcasts), save (when the page can be saved) and, for a list
// with a sort (Liked Songs), the browser's sort control.
Item {
    id: hero

    // The page's hero row (rows.js): { kindLabel, title, facts, image,
    // mosaic, round, glyph, play, shuffle, save: { uri, saved } | null,
    // sortable }.
    property var row: ({})
    property Component sortComponent: null
    property bool saved: row.save ? row.save.saved === true : false

    // Playback started from the hero.
    signal played

    function start(shuffled) {
        if (!hero.row.play)
            return;
        if (shuffled && !Spotify.shuffle)
            Spotify.toggleShuffle();
        Spotify.play(hero.row.play);
        hero.played();
    }

    function toggleSaved() {
        const want = !saved;
        saved = want;
        Spotify.saveToLibrary(row.save.uri, want, ok => {
            if (!ok)
                hero.saved = !want;
        });
    }

    height: 128

    RectangularShadow {
        anchors.fill: cover
        radius: cover.radius
        blur: 26
        offset.y: 10
        color: Theme.shadow
    }

    RowArt {
        id: cover

        x: 8
        y: 12
        size: 96
        image: hero.row.image || ""
        mosaic: hero.row.mosaic || []
        round: hero.row.round === true
        glyph: hero.row.glyph || "note"
        seed: hero.row.title || ""
    }

    Column {
        x: 120
        width: parent.width - x - 8
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: hero.row.kindLabel || ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            height: 16
            verticalAlignment: Text.AlignVCenter
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: hero.row.title || ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(20)
            font.weight: Font.Bold
            height: 26
            verticalAlignment: Text.AlignVCenter
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            topPadding: 1
            elide: Text.ElideRight
            text: hero.row.facts || ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            height: 17
            verticalAlignment: Text.AlignVCenter
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Item {
            width: 1
            height: 10
            visible: actions.visible
        }

        Row {
            id: actions

            visible: hero.row.play !== null && hero.row.play !== undefined || hero.row.save !== null && hero.row.save !== undefined || sort.active
            spacing: 6

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: hero.row.play !== null && hero.row.play !== undefined
                diameter: 40
                glyphSize: 20
                solid: true
                glyph: Icons.play
                label: "Play"
                onClicked: hero.start(false)
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: hero.row.shuffle === true && hero.row.play !== null && hero.row.play !== undefined
                diameter: 36
                glyph: Icons.shuffle
                label: "Shuffle"
                onClicked: hero.start(true)
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: hero.row.save !== null && hero.row.save !== undefined
                diameter: 36
                active: hero.saved
                glyph: hero.saved ? Icons.heart : Icons.heartOutline
                label: hero.saved ? "Remove from your library" : "Save to your library"
                onClicked: hero.toggleSaved()
            }
            Loader {
                id: sort

                anchors.verticalCenter: parent.verticalCenter
                active: hero.row.sortable === true && hero.sortComponent !== null
                sourceComponent: hero.sortComponent
            }
        }
    }
}
