// A web service's API key form (Wallhaven, the Steam Workshop): a hidden field, where the key is kept and what it unlocks, the error, then where to get one, Remove key, Cancel and Save.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.ui

// The head's key button opens it. HANDOFF "Field" with the password
// field's show or hide button, the error state under it, and the buttons
// (quiet, then primary) at the right. The key goes straight to
// isla-system, which hands it to the keyring (`secret-tool`) and never
// writes it anywhere; the field is cleared once it is kept. With no
// keyring running (`service.keyring`, probed as the form is created, and
// any `keyring` failure) the form says so and Save and Remove key are
// off: the key is never kept anywhere else. `service` is the page's
// singleton: `keyed`, `keyring`, `keyringError`, `setKey(key, cb)` and
// `probeKeyring()`. With `linkText`, a button at the left says where to
// get a key (`linkPressed`). Keys: field, eye, the link, Remove key (with
// a key), Cancel, Save (the last two that work).
Group {
    id: form

    required property var service
    // What the key is for and where it is kept, under the field.
    property string hint
    property string placeholder: "API key"
    property string linkText: ""
    property int focusIndex: -1
    property bool showKey: false
    property bool saving: false
    property string error: ""
    readonly property string shownError: error !== "" ? error : service.keyringError
    readonly property bool canSave: !saving && service.keyring
    readonly property var stopKeys: ["field", "eye"].concat(linkText !== "" ? ["link"] : [], service.keyed && canSave ? ["remove"] : [], ["cancel"], canSave ? ["save"] : [])
    readonly property int stops: stopKeys.length
    readonly property string focusKey: stopKeys[focusIndex] ?? ""

    signal closed
    signal linkPressed
    // Tab or an arrow out of the field: the page's next (1) or last (-1) stop.
    signal leave(int dir)

    function focusField() {
        input.forceActiveFocus();
    }

    function activate(i) {
        const key = stopKeys[i];
        if (key === "field")
            focusField();
        else if (key === "eye")
            showKey = !showKey;
        else if (key === "link")
            linkPressed();
        else if (key === "remove")
            remove();
        else if (key === "cancel")
            closed();
        else
            save();
    }

    // Keeps the typed key; an empty field does nothing (Enter on the form
    // as it opens must never touch the key kept). Only Remove key clears.
    function save() {
        const key = input.text.trim();
        if (key !== "")
            store(key);
    }

    function remove() {
        if (service.keyed)
            store("");
    }

    function store(key) {
        if (!canSave)
            return;
        saving = true;
        error = "";
        service.setKey(key, words => {
            form.saving = false;
            form.error = words;
            if (words === "") {
                input.text = "";
                form.closed();
            }
        });
    }

    // The page creates the form each time it opens.
    Component.onCompleted: service.probeKeyring()

    Item {
        width: parent.width
        height: column.height + 16

        Column {
            id: column

            x: 12
            y: 8
            width: parent.width - 24
            spacing: 0

            Rectangle {
                width: parent.width
                height: 40
                radius: 20
                color: Theme.input

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -2
                    radius: 22
                    color: "transparent"
                    border.width: 2
                    border.color: form.shownError !== "" ? Theme.danger : Theme.accent
                    visible: input.activeFocus || form.shownError !== ""
                }

                Glyph {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    size: 16
                    color: Theme.inkDim
                    text: Theme.glyph.key
                }

                TextInput {
                    id: input

                    x: 40
                    width: eye.x - 8 - x
                    height: 30
                    anchors.verticalCenter: parent.verticalCenter
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: form.showKey ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                    maximumLength: 128
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(14)
                    color: form.shownError !== "" ? Theme.danger : Theme.ink
                    selectionColor: Theme.accentTint2
                    selectedTextColor: Theme.ink
                    clip: true

                    Accessible.name: "API key"
                    Accessible.passwordEdit: !form.showKey

                    Keys.onReturnPressed: form.save()
                    Keys.onEnterPressed: form.save()
                    Keys.onEscapePressed: form.closed()
                    Keys.onTabPressed: form.leave(1)
                    Keys.onBacktabPressed: form.leave(-1)
                    Keys.onDownPressed: form.leave(1)
                    Keys.onUpPressed: form.leave(-1)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text === ""
                        text: form.service.keyed ? "A key is kept; type another to change it" : form.placeholder
                        font: input.font
                        color: Theme.inkFaint
                        renderType: Theme.textRendering
                    }
                }

                RoundButton {
                    id: eye

                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: form.showKey ? Theme.glyph.eyeOff : Theme.glyph.eye
                    label: form.showKey ? "Hide key" : "Show key"
                    focused: form.focusKey === "eye"
                    onClicked: form.showKey = !form.showKey
                }

                Ring {
                    shown: form.focusKey === "field" && !input.activeFocus
                    cornerRadius: 20
                }
            }

            Item {
                width: parent.width
                height: errorLine.visible ? errorLine.height + 8 : 0

                ErrorLine {
                    id: errorLine

                    x: 4
                    y: 8
                    width: parent.width - 8
                    text: form.shownError
                }
            }

            Text {
                x: 4
                width: parent.width - 8
                topPadding: 8
                wrapMode: Text.WordWrap
                lineHeight: 1.3
                text: form.hint
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }

            Item {
                width: parent.width
                height: 12 + 36

                PillButton {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    visible: form.linkText !== ""
                    text: form.linkText
                    glyph: Theme.glyph.openInNew
                    focused: form.focusKey === "link"
                    onClicked: form.linkPressed()
                }

                Row {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    spacing: 8

                    PillButton {
                        visible: form.service.keyed
                        text: "Remove key"
                        available: form.canSave
                        focused: form.focusKey === "remove"
                        onClicked: form.remove()
                    }
                    PillButton {
                        text: "Cancel"
                        focused: form.focusKey === "cancel"
                        onClicked: form.closed()
                    }
                    PillButton {
                        text: form.saving ? "Saving" : "Save"
                        primary: true
                        available: form.canSave && input.text.trim() !== ""
                        focused: form.focusKey === "save"
                        onClicked: form.save()
                    }
                }
            }
        }
    }
}
