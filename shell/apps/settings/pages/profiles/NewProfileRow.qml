// The list's last row: "New profile", which opens a name field with Save and Cancel.
import QtQuick
import qs.apps.settings.parts
import qs.control.display
import qs.control.parts
import qs.services.state

// Keyboard stops come as `stop`: "new", or "name", "save", "cancel".
Column {
    id: row

    property bool naming: false
    property string stop

    signal save(string name)
    signal leave

    function start() {
        naming = true;
        field.text = "";
        field.edit();
    }

    function edit() {
        field.edit();
    }

    function keep() {
        const name = field.text.trim();
        if (name === "") {
            field.edit();
            return;
        }
        naming = false;
        save(name);
    }

    function cancel() {
        naming = false;
        leave();
    }

    width: parent ? parent.width : 0

    InfoRow {
        visible: !row.naming
        glyph: Theme.glyph.plus
        title: qsTrId("settings.profilesPage.saveCurrentValues")
        sub: qsTrId("settings.profilesPage.asTheyAreNow")

        PillButton {
            small: true
            text: qsTrId("settings.profilesPage.newProfile")
            focused: row.stop === "new"
            onClicked: row.start()
        }
    }

    Item {
        visible: row.naming
        width: parent.width
        height: 56

        SettingsField {
            id: field

            x: 8
            y: 8
            width: buttons.x - 16
            label: qsTrId("settings.profilesPage.profileName")
            placeholder: label
            focused: row.stop === "name"
            onSubmitted: row.keep()
            onLeave: row.leave()
        }

        Row {
            id: buttons

            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            PillButton {
                small: true
                primary: true
                text: qsTrId("settings.profilesPage.save")
                focused: row.stop === "save"
                onClicked: row.keep()
            }
            PillButton {
                small: true
                text: qsTrId("settings.profilesPage.cancel")
                focused: row.stop === "cancel"
                onClicked: row.cancel()
            }
        }
    }
}
