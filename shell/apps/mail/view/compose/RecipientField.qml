pragma ComponentBehavior: Bound

// A recipients line of the composer (To, Cc, Bcc): people as chips and an input suggesting addresses the account has seen; Enter, Tab or a comma adds.
import QtQuick
import qs.apps.mail
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import qs.ui.motion
import "../mail-format.js" as F
import "../kit/glyphs.js" as G
import "draft.js" as Draft

Item {
    id: field

    property string label
    // [Person]
    property var people: []
    property var matches: []
    property int pick: 0
    readonly property alias input: input
    readonly property string typed: input.text.trim()

    signal changed(var people)
    signal sendWanted

    function add(p) {
        if (p && p.email && !people.some(x => Draft.same(x.email, p.email)))
            changed(people.concat([{
                    name: p.name || "",
                    email: p.email
                }]));
        input.text = "";
        matches = [];
    }

    // The highlighted suggestion, else the typed address when it is one.
    function commit() {
        if (matches.length)
            add(matches[Math.min(pick, matches.length - 1)]);
        else if (Draft.isAddress(typed))
            add({
                name: "",
                email: typed
            });
        else
            return false;
        return true;
    }

    function drop(email) {
        changed(people.filter(p => !Draft.same(p.email, email)));
    }

    function onKey(event) {
        const k = event.key;
        const enter = k === Qt.Key_Return || k === Qt.Key_Enter;
        if (enter && (event.modifiers & Qt.ControlModifier)) {
            commit();
            sendWanted();
            event.accepted = true;
        } else if (enter || k === Qt.Key_Comma || (k === Qt.Key_Tab && typed !== "")) {
            event.accepted = commit() || enter;
        } else if (k === Qt.Key_Backspace && input.text === "" && people.length) {
            drop(people[people.length - 1].email);
            event.accepted = true;
        } else if ((k === Qt.Key_Down || k === Qt.Key_Up) && matches.length) {
            pick = (pick + (k === Qt.Key_Down ? 1 : matches.length - 1)) % matches.length;
            event.accepted = true;
        }
    }

    implicitHeight: Math.max(32, flow.implicitHeight + 4) + (list.visible ? list.implicitHeight + 4 : 0)

    // The query waits 150 ms of quiet typing.
    Timer {
        id: ask

        interval: 150
        onTriggered: {
            const q = field.typed;
            if (q.length < 2) {
                field.matches = [];
                return;
            }
            MailStore.contacts(q, people => {
                if (q === field.typed) {
                    field.matches = (people || []).filter(p => !field.people.some(x => Draft.same(x.email, p.email))).slice(0, 4);
                    field.pick = 0;
                }
            });
        }
    }

    Text {
        y: 8
        text: field.label
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12.5)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    MouseArea {
        anchors.fill: flow
        cursorShape: Qt.IBeamCursor
        onClicked: input.forceActiveFocus()
    }

    Flow {
        id: flow

        x: 56
        y: 2
        width: parent.width - x
        spacing: 4

        Repeater {
            id: chips

            model: field.people

            Rectangle {
                id: chip

                required property var modelData

                width: chipRow.implicitWidth + 6
                height: 28
                radius: 14
                color: Theme.fillHover

                Row {
                    id: chipRow

                    x: 3
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5

                    Avatar {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 22
                        person: chip.modelData
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: F.name(chip.modelData)
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12.5)
                        color: Theme.ink
                        renderType: Theme.textRendering
                    }
                    CircleButton {
                        anchors.verticalCenter: parent.verticalCenter
                        diameter: 22
                        dim: true
                        glyph: G.close
                        glyphSize: 12
                        label: "Remove " + F.name(chip.modelData)
                        onClicked: field.drop(chip.modelData.email)
                    }
                }
            }
        }
        TextInput {
            id: input

            readonly property Item last: chips.count ? chips.itemAt(chips.count - 1) : null
            readonly property real rest: last ? flow.width - last.x - last.width - flow.spacing : flow.width

            width: rest >= 80 ? rest : flow.width
            height: 28
            verticalAlignment: TextInput.AlignVCenter
            leftPadding: 4
            clip: true
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            renderType: Theme.textRendering
            Accessible.name: field.label
            onTextEdited: ask.restart()
            onActiveFocusChanged: if (!activeFocus && field.typed !== "")
                field.commit()
            Keys.onPressed: event => field.onKey(event)
        }
    }

    Column {
        id: list

        anchors.top: flow.bottom
        anchors.topMargin: 4
        x: 52
        width: parent.width - x
        visible: input.activeFocus && field.matches.length > 0

        Repeater {
            model: field.matches

            Rectangle {
                id: hit

                required property var modelData
                required property int index

                width: list.width
                height: 34
                radius: 10
                color: hit.index === field.pick || hitMouse.hot ? Theme.fillHover : Qt.alpha(Theme.fillHover, 0)

                Avatar {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    size: 22
                    person: hit.modelData
                }
                Text {
                    x: 36
                    width: parent.width - 44
                    anchors.verticalCenter: parent.verticalCenter
                    text: F.full(hit.modelData)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12.5)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                MotionArea {
                    id: hitMouse

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: field.add(hit.modelData)
                }
            }
        }
    }
}
