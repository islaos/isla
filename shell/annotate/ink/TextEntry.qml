// The Text tool's field: typed where the layer was clicked (its line centred on the click), bold 30 px in the ink's color, into the drawing on Enter or the next click; Esc drops it.
import QtQuick
import qs.services.state

// Rendered like the text node it becomes (Qt's own rendering), so the
// words do not shift as they are committed.
TextInput {
    id: entry

    property bool active: false

    signal committed(real x, real y, string text)
    signal closed

    function begin(px, py) {
        commit();
        x = Math.round(px);
        y = Math.round(py - metrics.height / 2);
        text = "";
        active = true;
        forceActiveFocus();
    }

    function commit() {
        if (!active)
            return;
        active = false;
        if (text.trim() !== "")
            committed(x, y, text);
        text = "";
        closed();
    }

    function cancel() {
        if (!active)
            return;
        active = false;
        text = "";
        closed();
    }

    visible: active
    enabled: active
    font.family: Theme.font
    font.pixelSize: 30
    font.weight: Font.Bold
    renderType: TextInput.QtRendering
    selectByMouse: true
    Keys.onReturnPressed: commit()
    Keys.onEnterPressed: commit()
    Keys.onEscapePressed: cancel()

    Accessible.name: qsTrId("annotate.textEntry.text")

    FontMetrics {
        id: metrics

        font: entry.font
    }
}
