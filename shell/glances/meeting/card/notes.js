// The decline notes: the value stays English (it is compared and sent), the chip shows it in the interface's language.
.pragma library

function label(note) {
    switch (note) {
    case "5 min late":
        return qsTr("5 min late");
    case "In another meeting":
        return qsTr("In another meeting");
    case "I'll watch the recording":
        return qsTr("I'll watch the recording");
    }
    return note;
}
