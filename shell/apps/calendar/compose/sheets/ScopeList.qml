pragma ComponentBehavior: Bound
// The recurring scope radio rows (36 px): This event, This and following events, All events; Up and Down move the choice.
import QtQuick
import qs.services.state
import qs.ui
import "../glyphs.js" as G

FocusScope {
    id: list

    // "instance" | "following" | "all"
    property string value: "instance"
    readonly property var scopes: [
        {
            "value": "instance",
            "text": qsTrId("calendar.scopeList.onlyThisEvent")
        },
        {
            "value": "following",
            "text": qsTrId("calendar.scopeList.thisAndFollowingEvents")
        },
        {
            "value": "all",
            "text": qsTrId("calendar.scopeList.allEvents")
        }
    ]

    function step(delta) {
        const i = scopes.findIndex(s => s.value === value);
        value = scopes[(i + delta + scopes.length) % scopes.length].value;
    }

    implicitHeight: column.implicitHeight
    activeFocusOnTab: true
    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)

    Column {
        id: column

        width: parent.width
        spacing: 2

        Repeater {
            model: list.scopes

            Rectangle {
                id: row

                required property var modelData
                readonly property bool on: list.value === modelData.value

                width: column.width
                height: Math.max(36, label.implicitHeight + 14)
                radius: 12
                color: on ? Theme.fillHover : mouse.containsMouse ? Theme.fill : "transparent"
                border.width: on && list.activeFocus ? 2 : 0
                border.color: Theme.accent
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.text
                Accessible.checked: on

                Glyph {
                    id: radio

                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.on ? G.radioOn : G.radioOff
                    size: 18
                    color: row.on ? Theme.accent : Theme.inkFaint
                }
                Text {
                    id: label

                    anchors.left: radio.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.text
                    font.family: Theme.font
                    font.pointSize: Theme.pt(13.5)
                    font.weight: row.on ? Font.Bold : Font.Normal
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        list.value = row.modelData.value;
                        list.forceActiveFocus();
                    }
                }
            }
        }
    }
}
