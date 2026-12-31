// An app's name for the in-use rows: made safe to show (services/text/names.js), "An app" when nothing is left of it, and isolated inside a sentence.
.pragma library
.import "../text/names.js" as Clean

// The app names itself (PipeWire's application.name, a process's comm),
// so its name is untrusted.
const UNNAMED = QT_TRID_NOOP("privacy.apps.anApp");

function safe(raw) {
    return Clean.safe(raw, qsTrId(UNNAMED));
}

// For "{app} is using the camera": the name cannot reorder the words
// around it.
function isolate(raw) {
    return Clean.isolate(raw, qsTrId(UNNAMED));
}
