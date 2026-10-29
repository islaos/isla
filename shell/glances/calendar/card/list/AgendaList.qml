pragma ComponentBehavior: Bound

// The Agenda card's list box: the rounded fill holding today and tomorrow; only it scrolls, with edge fades while it does.
import QtQuick
import qs.services.state
import qs.ui.scroll
import "../../widgets/fmt.js" as Fmt

// Fill, radius 22, padding 6. `items` is the card model's flat list
// (agenda-model.js). The fades are 22 px on top while scrolled and 28 px at
// the bottom while more is below, in the box's own colour. The time column
// is 40 px, or the locale's widest time ("10:58 PM") at 13 px bold; the bars,
// brackets, now line and the 60 px insets follow it.
Rectangle {
    id: box

    property var items: []
    property string focusId: ""
    property bool focusShown: false
    property string pending: ""

    signal toggled(string id)
    signal unfolded(string which)
    signal answered(string id, string response)

    readonly property color tone: Qt.tint(Theme.sheet, Theme.fill)
    readonly property real timeWidth: Math.max(40, Math.ceil(widest.advanceWidth))

    TextMetrics {
        id: widest

        font.family: Theme.font
        font.pointSize: Theme.pt(13)
        font.bold: true
        text: Fmt.widestTime()
    }

    // Keeps a row (and its open peek) inside the scrolled list; `later`
    // waits for the list to lay out its new items first.
    function reveal(id, later) {
        if (later)
            pending = id;
        else
            place(id);
    }

    function scrollToEnd() {
        flick.contentY = Math.max(0, flick.contentHeight - flick.height);
    }

    function place(id) {
        const k = items.findIndex(x => x.kind === "row" && x.event.id === id);
        if (k < 0)
            return;
        const n = items[k + 1];
        const a = rows.itemAt(k);
        const b = n && n.kind === "peek" && n.event.id === id ? rows.itemAt(k + 1) : a;
        if (!a || !b)
            return;
        const top = column.y + a.y, bottom = column.y + b.y + b.height;
        const max = Math.max(0, flick.contentHeight - flick.height);
        if (top < flick.contentY)
            flick.contentY = Math.max(0, top - 6);
        else if (bottom > flick.contentY + flick.height)
            flick.contentY = Math.min(max, Math.min(top - 6, bottom - flick.height + 6));
    }

    implicitHeight: column.implicitHeight + 12
    radius: 22
    color: Theme.fill

    Flickable {
        id: flick

        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: column.implicitHeight + 12
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height + 1

        Column {
            id: column

            x: 6
            y: 6
            width: flick.width - 12
            onPositioningComplete: {
                flick.returnToBounds();
                if (box.pending !== "") {
                    box.place(box.pending);
                    box.pending = "";
                }
            }

            Repeater {
                id: rows

                model: box.items

                delegate: ListItem {
                    focusId: box.focusId
                    timeWidth: box.timeWidth
                    focusShown: box.focusShown
                    onToggled: id => box.toggled(id)
                    onUnfolded: which => box.unfolded(which)
                    onAnswered: (id, response) => box.answered(id, response)
                }
            }
        }

        EdgeScroll {}
    }

    Rectangle {
        visible: flick.contentY > 1
        width: parent.width
        height: 22
        topLeftRadius: 22
        topRightRadius: 22
        gradient: Gradient {
            GradientStop {
                position: 0
                color: box.tone
            }
            GradientStop {
                position: 1
                color: Qt.alpha(box.tone, 0)
            }
        }
    }
    Rectangle {
        visible: flick.contentY < flick.contentHeight - flick.height - 1
        y: parent.height - height
        width: parent.width
        height: 28
        bottomLeftRadius: 22
        bottomRightRadius: 22
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(box.tone, 0)
            }
            GradientStop {
                position: 1
                color: box.tone
            }
        }
    }
}
