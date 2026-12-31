// A web service's API key form (Wallhaven, the Steam Workshop): a hidden field, where the key is kept and what it unlocks, the error, then where to get one, Remove key, Cancel and Save.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.state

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
    property string placeholder: qsTrId("control.keyForm.apiKey")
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
        field.input.forceActiveFocus();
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
        const key = field.input.text.trim();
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
                field.input.text = "";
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

            KeyField {
                id: field

                form: form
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

            KeyButtons {
                form: form
                inputText: field.input.text
            }
        }
    }
}
