pragma ComponentBehavior: Bound
// The form's guests: 26 px chips and a text input, with "People from <account>" suggestions from that account's cached events.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.ui
import "../../../core/dates.js" as Dates
import "../../glyphs.js" as G

Column {
    id: field

    // [{ name, email }]
    property var guests: []
    property string accountId
    readonly property var account: CalendarStore.revision >= 0 && accountId ? CalendarStore.account(accountId) : null
    readonly property string query: Dates.fold(input.text.trim())
    readonly property var matches: query === "" || !account ? [] : CalendarStore.guests(accountId).filter(p => !guests.some(g => g.email === p.email) && (Dates.fold(p.name).split(" ").some(w => w.startsWith(query)) || p.email.startsWith(query))).slice(0, 3)
    readonly property bool byEmail: matches.length === 0 && /@/.test(query)

    signal changed(var guests)
    // Keys the form wants first (Ctrl+Enter).
    signal keyPressed(KeyEvent event)

    function addGuest(p) {
        if (!guests.some(g => g.email === p.email))
            changed(guests.concat([{
                    name: p.name,
                    email: p.email
                }]));
        input.text = "";
        input.forceActiveFocus();
    }
    function addFirst() {
        if (matches.length)
            addGuest(matches[0]);
        else if (byEmail)
            addGuest({
                name: input.text.trim(),
                email: input.text.trim()
            });
    }
    function drop(email) {
        changed(guests.filter(g => g.email !== email));
    }
    // Scenes: types a query and picks the first suggestion.
    function typeAndPick(text) {
        input.text = text;
        addFirst();
    }

    spacing: 4

    Rectangle {
        width: parent.width
        height: Math.max(34, flow.implicitHeight + 6)
        radius: 17
        color: Theme.fill
        border.width: input.activeFocus ? 1.5 : 0
        border.color: Theme.accent

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onClicked: input.forceActiveFocus()
        }
        Flow {
            id: flow

            x: 6
            y: 3
            width: parent.width - 12
            spacing: 4

            Repeater {
                id: tokens

                model: field.guests

                Rectangle {
                    id: token

                    required property var modelData

                    width: tokenRow.implicitWidth + 4
                    height: 26
                    radius: 13
                    color: Theme.fillHover

                    Row {
                        id: tokenRow

                        x: 4
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5

                        Avatar {
                            anchors.verticalCenter: parent.verticalCenter
                            name: token.modelData.name
                            size: 18
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: token.modelData.name.includes("@") ? token.modelData.name : Dates.first(token.modelData.name)
                            font.family: Theme.font
                            font.pointSize: Theme.pt(12.5)
                            color: Theme.ink
                            renderType: Theme.textRendering
                        }
                        CircleButton {
                            anchors.verticalCenter: parent.verticalCenter
                            diameter: 22
                            dim: true
                            glyph: G.close
                            glyphSize: 12
                            label: "Remove " + token.modelData.name
                            onClicked: field.drop(token.modelData.email)
                        }
                    }
                }
            }
            TextInput {
                id: input

                // The rest of the last chip's line, or a line of its own under 40 px.
                readonly property Item last: tokens.count ? tokens.itemAt(tokens.count - 1) : null
                readonly property real rest: last ? flow.width - last.x - last.width - flow.spacing : flow.width

                width: rest >= 40 ? rest : flow.width
                height: 28
                verticalAlignment: TextInput.AlignVCenter
                leftPadding: 6
                clip: true
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.ink
                selectionColor: Theme.accent
                selectedTextColor: Theme.inkOnAccent
                renderType: Theme.textRendering
                Accessible.name: "Guests"
                Keys.onPressed: event => {
                    field.keyPressed(event);
                    if (event.accepted)
                        return;
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        event.accepted = true;
                        field.addFirst();
                    } else if (event.key === Qt.Key_Backspace && input.text === "" && field.guests.length) {
                        event.accepted = true;
                        field.drop(field.guests[field.guests.length - 1].email);
                    }
                }

                Text {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === "" && field.guests.length === 0
                    text: "Guests (name or email)"
                    font: input.font
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }
        }
    }
    Suggestions {
        width: parent.width
        visible: field.query !== ""
        label: field.account ? "People from " + field.account.label : ""
        people: field.matches
        byEmail: field.byEmail ? input.text.trim() : ""
        none: field.account ? "No one in " + field.account.label + " by that name. Type the email." : ""
        onPicked: p => field.addGuest(p)
    }
}
