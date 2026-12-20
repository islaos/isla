pragma ComponentBehavior: Bound

// One item of the Agenda card's list: a section line, a fold line, the now line, a note, a row, a peek or the loading skeleton, plus its piece of an overlap bracket.
import QtQuick
import qs.glances.calendar.card.list.lines

// Section: padding 6 10 4, 12 px, title bold ink dim, note faint on the
// right. `inset` is the bars' x (60 with the 40 px time column). Fold line:
// 24 tall, text at the inset, 12 px faint (ink on hover). Now line: 2 px
// danger from 6 px left of the inset to 8 px short of the end, an 8 px dot
// centred on its start, 4 px above and below. Note: 28 tall, at the inset.
Item {
    id: holder

    required property var modelData
    property string focusId: ""
    property bool focusShown: false
    property real timeWidth: 40

    signal toggled(string id)
    signal unfolded(string which)
    signal answered(string id, string response)

    readonly property string kind: modelData.kind
    readonly property real inset: 20 + timeWidth

    width: parent ? parent.width : 0
    implicitHeight: loader.item ? (loader.item as Item).implicitHeight : 0

    Loader {
        id: loader

        width: parent.width
        sourceComponent: {
            switch (holder.kind) {
            case "section":
                return sectionLine;
            case "more":
                return moreLine;
            case "now":
                return nowLine;
            case "note":
                return noteLine;
            case "row":
                return row;
            case "peek":
                return peek;
            case "skeleton":
                return skeleton;
            }
            return null;
        }
    }

    Bracket {
        x: holder.inset - 7
        part: holder.modelData.bracket || ""
    }

    Component {
        id: sectionLine

        SectionLine {
            line: holder.modelData
        }
    }

    Component {
        id: moreLine

        MoreLine {
            line: holder.modelData
            inset: holder.inset
            onUnfolded: which => holder.unfolded(which)
        }
    }

    Component {
        id: nowLine

        NowLine {
            inset: holder.inset
        }
    }

    Component {
        id: noteLine

        NoteLine {
            line: holder.modelData
            inset: holder.inset
        }
    }

    Component {
        id: row

        AgendaRow {
            item: holder.modelData
            timeWidth: holder.timeWidth
            focused: holder.focusShown && holder.focusId === holder.modelData.event.id
            onToggled: holder.toggled(holder.modelData.event.id)
        }
    }

    Component {
        id: peek

        AgendaPeek {
            item: holder.modelData
            inset: holder.inset
            onAnswered: response => holder.answered(holder.modelData.event.id, response)
        }
    }

    Component {
        id: skeleton

        SkeletonRows {}
    }
}
