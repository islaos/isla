// Annotate's layer keys: Esc cancels (the text, the crop, Capture's pick list or region, else Annotate), Enter applies a crop or starts a recording, Ctrl+Z undoes and Ctrl+C copies.
import QtQuick
import qs.services.annotate
import qs.services.capture

QtObject {
    function handle(event) {
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        const stage = Annotate.stage;
        if (event.key === Qt.Key_Escape)
            Qt.callLater(stage === "crop" ? Annotate.cancelCrop : stage === "capture" ? Capture.back : Annotate.cancel);
        else if (enter && stage === "crop")
            Annotate.applyCrop();
        else if (enter && stage === "capture")
            Capture.record();
        else if (stage === "draw" && ctrl && event.key === Qt.Key_Z)
            Annotate.undo();
        else if (stage === "draw" && ctrl && event.key === Qt.Key_C)
            Annotate.copy();
        else
            return;
        event.accepted = true;
    }
}
