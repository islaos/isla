// The selection over the layer for Capture (an area, a window, a recording's region) and for Crop: InkSelect in the mode the stage asks for, its size in pixels beside it, and what it picks handed to Capture or Annotate.
import QtQuick
import Isla.Ink
import qs.services.annotate
import qs.services.capture
import qs.services.state

// Nothing shows while a screen copy is on its way (`hidden`), while a
// countdown lets the pointer through, or outside Capture and Crop. The
// rectangle is set from here when a region is picked or Crop starts;
// after that InkSelect moves it, and only a release (or a ratio) reports
// it, so no script runs while it is dragged.
Item {
    id: selection

    // The image's place, or the whole layer: the rectangle stays inside.
    required property rect whole
    required property bool hidden

    readonly property string wanted: {
        if (!Annotate.idle)
            return "";
        if (Annotate.stage === "crop")
            return "adjust"; // i18n: not text
        if (Annotate.stage !== "capture" || Capture.phase === "countdown")
            return "";
        if (Capture.phase === "region")
            return "adjust"; // i18n: not text
        return Capture.target === "monitor" ? "" : Capture.target === "window" ? "window" : "pick"; // i18n: not text
    }
    readonly property bool sized: sel.mode === "adjust" || sel.dragging
    // A drag has started since the layer came: the hint has done its job.
    property bool dragged: false

    InkSelect {
        id: sel

        anchors.fill: parent
        mode: selection.hidden ? "" : selection.wanted
        bounds: selection.whole
        windows: Annotate.stage === "capture" ? Capture.windows : []
        ratio: Annotate.stage === "crop" ? Annotate.cropRatio : 0
        dim: Theme.scrim
        accent: Theme.accent
        onPicked: rect => Capture.picked(rect)
        onAdjusted: {
            if (Annotate.stage === "crop")
                Annotate.cropDraft = rect;
            else
                Capture.region = rect;
        }
        onDraggingChanged: if (sel.dragging)
            selection.dragged = true
    }

    SelectHint {
        visible: !selection.dragged && (sel.mode === "pick" || sel.mode === "window") && Capture.menu === ""
        text: sel.mode === "window" ? qsTrId("annotate.selection.clickAWindow") : qsTrId("annotate.selection.dragARegionOrClick")
    }

    Connections {
        target: Capture

        function onRegionChanged() {
            sel.rect = Capture.region;
        }
    }

    Connections {
        target: Annotate

        function onStageChanged() {
            if (Annotate.stage !== "crop")
                return;
            sel.rect = Annotate.cropDraft.width > 0 ? Annotate.cropDraft : selection.whole;
            Annotate.cropDraft = sel.rect;
        }
    }

    // The size in the PNG's pixels, under the rectangle's right end (over
    // it near the bottom of the screen).
    Rectangle {
        readonly property real below: sel.rect.y + sel.rect.height + 8

        visible: selection.sized && !selection.hidden && sel.rect.width > 0
        x: Math.max(8, Math.min(sel.rect.x + sel.rect.width - width, selection.width - width - 8))
        y: below + height + 8 > selection.height ? sel.rect.y + sel.rect.height - height - 8 : below
        width: size.implicitWidth + 16
        height: 24
        radius: 12
        color: Theme.sheet

        Text {
            id: size

            anchors.centerIn: parent
            text: Math.round(sel.rect.width * Annotate.scale) + " × " + Math.round(sel.rect.height * Annotate.scale)
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }
}
