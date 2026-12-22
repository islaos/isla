pragma ComponentBehavior: Bound

// One feature on the Features map: its 16 px glyph, its name with the accent dot while it is new, and its keys as keycaps (or the words that stand for them); lit by the pointer or the keys, dimmed when a search leaves it out.
import QtQuick
import qs.control.parts
import qs.services.guide
import qs.services.state
import qs.switcher
import qs.ui
import qs.ui.motion
import "../services/guide/features.js" as Registry

// 32 high, radius 10; the glyph in a 20 slot at 8, the name 13 px ink,
// keycaps 4 apart at 8 from the right edge. The row under the pointer or
// the keys is the selected one (Guide.selected): the fill (HoverFill, by
// opacity), and the focus ring when a key put it there. A search that
// leaves it out dims it to 34% and it stops taking the pointer.
Item {
    id: row

    required property var entry
    readonly property bool lit: Guide.query === "" || Guide.matched.includes(entry.id)
    readonly property bool selected: Guide.selected === entry.id
    readonly property var caps: Registry.keycaps(entry)

    height: 32
    opacity: lit ? 1 : 0.34

    Accessible.role: Accessible.Button
    Accessible.name: Registry.text(entry.name) + ", " + Registry.text(entry.line) + (caps.length > 0 ? ", " + caps.join("+") : "")
    Accessible.onPressAction: Guide.run(entry.id)

    HoverFill {
        radius: 10
        color: Theme.fill
        on: row.selected && row.lit && !mouse.pressed
    }
    HoverFill {
        radius: 10
        color: Theme.fillPress
        on: mouse.pressed
        instant: true
    }

    Glyph {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        size: 16
        color: Theme.inkDim
        text: Theme.glyph[row.entry.glyph] ?? ""
    }

    Row {
        x: 36
        width: trail.x - 8 - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - (dot.visible ? 12 : 0))
            elide: Text.ElideRight
            text: Registry.text(row.entry.name)
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Rectangle {
            id: dot

            anchors.verticalCenter: parent.verticalCenter
            visible: Guide.isNew(row.entry.id)
            width: 6
            height: 6
            radius: 3
            color: Theme.accent
        }
    }

    Row {
        id: trail

        x: row.width - width - 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: row.caps

            delegate: Keycap {
                required property string modelData

                key: modelData
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.caps.length === 0 && (row.entry.hint ?? "") !== ""
            text: Registry.text(row.entry.hint)
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Ring {
        shown: row.selected && Guide.keyed
        cornerRadius: 10
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        enabled: row.lit
        cursorShape: row.entry.opens === false ? Qt.ArrowCursor : Qt.PointingHandCursor
        onMoved: Guide.select(row.entry.id, false)
        onClicked: Guide.run(row.entry.id)
    }
}
