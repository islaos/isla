// The decline notes: the value stays English (it is compared and sent), the chip shows it in the interface's language.
.pragma library

function label(note) {
    switch (note) {
        case "5 min late": // i18n: not text
            return qsTrId("glances.notes.5MinLate");
        case "In another meeting": // i18n: not text
            return qsTrId("glances.notes.inAnotherMeeting");
        case "I'll watch the recording": // i18n: not text
            return qsTrId("glances.notes.illWatchTheRecording");
    }
    return note;
}
