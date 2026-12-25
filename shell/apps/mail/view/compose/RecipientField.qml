pragma ComponentBehavior: Bound

// A recipients line of the composer (To, Cc, Bcc): people as chips and an input suggesting addresses the account has seen; Enter, Tab or a comma adds.
import QtQuick
import qs.apps.mail.view.compose.recipient
import qs.services.state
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
            changed(people.concat([
                {
                    name: p.name || "",
                    email: p.email
                }
            ]));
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

    RecipientSearch {
        id: ask

        owner: field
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

            RecipientChip {
                id: chip

                onRemoveWanted: field.drop(chip.modelData.email)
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

    RecipientSuggestions {
        id: list

        owner: field
        anchors.top: flow.bottom
        anchors.topMargin: 4
        x: 52
        width: parent.width - x
        visible: input.activeFocus && field.matches.length > 0
    }
}
