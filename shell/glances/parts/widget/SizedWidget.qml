// The base of a widget with its own content: one component per size, made only for the size it has.
import QtQuick

Item {
    id: widget

    property string size: "S"
    // The panel is on screen: what samples or polls holds only then.
    property bool live: false
    property Component smallForm: null
    property Component wideForm: null
    property Component largeForm: null

    Loader {
        anchors.fill: parent
        sourceComponent: {
            if (widget.size === "S")
                return widget.smallForm;
            // i18n: not text
            return widget.size === "Wide" ? widget.wideForm : widget.largeForm;
        }
    }
}
