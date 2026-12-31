pragma ComponentBehavior: Bound
// Preview of Find's selected hit (v2-2): a large thumbnail, its name and kind, and the actions with their keys.
import QtQuick
import qs.apps.files
import "../quicklook/preview-labels.js" as Labels
import qs.apps.files.widgets
import qs.apps.files.search.parts
import qs.services.demo
import qs.services.state
import qs.ui

Rectangle {
    id: card

    required property SearchModel finder
    // Demo mode: the selected hit lives outside ~/Demo.
    readonly property bool veiled: !!finder.current && !Demo.reveals(finder.current.path)

    radius: 20
    color: Theme.raised

    FileThumb {
        id: big

        x: 16
        y: 16
        width: parent.width - 32
        height: Math.min(200, parent.height * 0.45)
        radius: 12
        size: "x-large"
        entry: card.finder.current
    }

    Column {
        anchors.top: big.bottom
        anchors.topMargin: 14
        x: 16
        width: parent.width - 32
        spacing: 4

        Text {
            width: parent.width
            text: card.finder.current ? card.finder.current.name : ""
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
            layer.enabled: card.veiled
            layer.effect: DemoBlur {}
        }
        Text {
            width: parent.width
            text: card.finder.current ? qsTrId("files.previewCard.in").arg(card.finder.current.dir ? qsTrId("files.previewCard.folder") : Labels.kindName(card.finder.current.kind) + ", " + Files.formatSize(card.finder.current.size)).arg(card.finder.place(card.finder.current)) : ""
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
            layer.enabled: card.veiled
            layer.effect: DemoBlur {}
        }

        Item {
            width: 1
            height: 8
        }

        Repeater {
            model: [
                {
                    "glyph": FileIcons.open,
                    "text": card.finder.current && card.finder.current.dir ? qsTrId("files.previewCard.openFolder") : qsTrId("files.previewCard.open"),
                    // i18n: not text
                    "keys": ["Enter"],
                    "run": () => card.finder.activate(card.finder.current, false)
                },
                {
                    "glyph": FileIcons.folderOpen,
                    "text": qsTrId("files.previewCard.showInFolder"),
                    // i18n: not text
                    "keys": ["Ctrl", "Enter"],
                    "run": () => card.finder.activate(card.finder.current, true)
                },
                {
                    "glyph": FileIcons.link,
                    "text": qsTrId("files.previewCard.copyPath"),
                    // i18n: not text
                    "keys": ["Ctrl", "C"],
                    "run": () => card.finder.copyPath()
                },
                {
                    "glyph": FileIcons.eye,
                    "text": qsTrId("files.previewCard.quickLook"),
                    // i18n: not text
                    "keys": ["Space"],
                    "run": () => card.finder.desk.quickLookEntries([card.finder.current], 0)
                }
            ]

            PreviewAction {
                id: action

                required property var modelData

                width: parent.width
                glyph: modelData.glyph
                label: modelData.text
                keys: modelData.keys
                visible: !(modelData.glyph === FileIcons.eye && card.finder.current && card.finder.current.dir)
                onTriggered: modelData.run()
            }
        }
    }
}
