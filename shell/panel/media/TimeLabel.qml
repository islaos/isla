// A 38 px tabular time label (elapsed or total) at the ends of the seek bar.
import QtQuick
import qs.services.state
import qs.ui

Text {
    width: 38
    font.family: Theme.font
    font.pixelSize: Theme.fs(11)
    font.features: {
        "tnum": 1
    }
    color: Theme.inkDim
    renderType: Theme.textRendering
}
