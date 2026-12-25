// The stepper rail, after the mock: steps in groups, an icon disc each, a selection that slides on a spring.
import io.calamares.ui 1.0
import io.calamares.core 1.0
import QtQuick 2.15

Rectangle {
    id: rail
    color: "{{sheet}}"
    implicitWidth: 244
    clip: true

    readonly property int cur: ViewManager.currentStepIndex
    readonly property string curName: labels[cur] !== undefined ? labels[cur] : ""
    property var labels: []
    function groupOf(n) {
        if (n === "Welcome" || n === "Location" || n === "Keyboard" || n === "Graphics")
            return "Setup";
        if (n === "Partitions")
            return "Disk";
        if (n === "Users")
            return "You";
        return "Install";
    }
    function footer() {
        // The Finish page says whether it worked: the sidebar cannot tell a failure.
        if (cur >= steps.count - 1 && steps.count > 0)
            return "";
        if (curName === "Install")
            return qsTr("Installing. Keep the computer on and plugged in.");
        return qsTr("Nothing is written to your disk until you press Install.");
    }

    Rectangle {
        anchors {
            fill: parent
            margins: 12
            rightMargin: 0
        }
        radius: 16
        color: "{{raised}}"

        Row {
            x: 16
            y: 14
            spacing: 10
            Image {
                source: Branding.imagePath(Branding.ProductLogo)
                width: 28
                height: 28
                sourceSize: Qt.size(56, 56)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Branding.string(Branding.ProductName)
                color: "{{ink}}"
                font {
                    pixelSize: 15
                    bold: true
                }
            }
        }

        Rectangle {
            id: pick
            property Item target: steps.itemAt(rail.cur)
            x: 8
            width: parent.width - 16
            height: 36
            radius: 10
            color: "{{selected}}"
            y: target ? col.y + target.y + target.head : 0
            visible: target !== null && rail.cur < steps.count - 1
            Behavior on y {
                SpringAnimation {
                    spring: 4
                    damping: 0.4
                    epsilon: 0.5
                }
            }
        }

        Column {
            id: col
            x: 8
            y: 56
            width: parent.width - 16
            Repeater {
                id: steps
                model: ViewManager
                Item {
                    id: row
                    readonly property bool now: index === rail.cur
                    readonly property bool done: index < rail.cur
                    readonly property bool first: index === 0 || rail.groupOf(display) !== rail.groupOf(rail.labels[index - 1])
                    readonly property int head: first ? 26 : 0
                    width: parent.width
                    height: head + 38
                    Component.onCompleted: {
                        var l = rail.labels.slice();
                        l[index] = display;
                        rail.labels = l;
                    }
                    Text {
                        visible: row.first
                        x: 6
                        y: 8
                        text: rail.groupOf(display)
                        color: "{{disabled}}"
                        font {
                            pixelSize: 11
                            bold: true
                        }
                    }
                    Rectangle {
                        x: 12
                        y: row.head + 9
                        width: 20
                        height: 20
                        radius: 10
                        color: row.done ? "{{accent}}" : "{{ink12}}"
                        border {
                            width: row.now ? 2 : 0
                            color: "{{accent}}"
                        }
                        Icon {
                            anchors.centerIn: parent
                            width: 12
                            height: 12
                            name: row.done ? "done" : display
                            tint: row.done ? "{{inkOnAccent}}" : (row.now ? "{{accent}}" : "{{disabled}}")
                        }
                    }
                    Text {
                        x: 44
                        y: row.head
                        height: 38
                        verticalAlignment: Text.AlignVCenter
                        text: display
                        color: row.now || row.done ? "{{ink}}" : "{{inkFaint}}"
                        font {
                            pixelSize: 13
                            bold: row.now
                        }
                    }
                }
            }
        }

        Text {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                margins: 16
            }
            wrapMode: Text.WordWrap
            text: rail.footer()
            color: "{{inkDim}}"
            font.pixelSize: 12
        }
    }
}
