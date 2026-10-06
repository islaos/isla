// The agenda's now line: 2 px in the danger colour from the rows' bar column, a 10 px dot at its start.
import QtQuick
import qs.services.state

Item {
    id: line

    // Where the rows' colour bars sit.
    required property real barX

    height: 10

    Rectangle {
        x: line.barX - 6
        y: 4
        width: parent.width - x - 10
        height: 2
        color: Theme.danger
    }
    Rectangle {
        x: line.barX - 11
        width: 10
        height: 10
        radius: 5
        color: Theme.danger
    }
}
