// Dev only (ISLA_DEV=1): the scene runner's handle on the form: set(field, value) as typing would, save(), openPicker().
import QtQuick
import Quickshell

Loader {
    id: loader

    required property var form
    required property var body

    visible: false
    active: Quickshell.env("ISLA_DEV") === "1" // i18n: not text
    source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
    onLoaded: {
        item.name = "form";
        item.screen = "";
        item.view = hook;
    }

    QtObject {
        id: hook

        function set(field, value) {
            if (field === "start")
                loader.body.startField.type(value);
            else if (field === "end")
                loader.form.set("end", loader.body.startField.read(value) || loader.form.f.end);
            else if (field === "guests")
                value.forEach(q => loader.body.guestField.typeAndPick(q));
            else
                loader.form.set(field, value);
        }
        function save() {
            loader.form.save();
        }
        function openPicker() {
            loader.form.openPicker(loader.body.pickerButton);
        }
    }
}
