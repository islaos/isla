// What a crop leaves out, under the scrim: four bands around the crop, nothing without one.
import QtQuick
import qs.services.state

Item {
    id: shade

    // Layer coordinates; empty: no crop.
    property rect crop: Qt.rect(0, 0, 0, 0)
    readonly property bool on: crop.width > 0 && crop.height > 0

    visible: on

    component Band: Rectangle {
        color: Theme.scrim
    }

    Band {
        width: shade.width
        height: shade.crop.y
    }
    Band {
        y: shade.crop.y + shade.crop.height
        width: shade.width
        height: shade.height - y
    }
    Band {
        y: shade.crop.y
        width: shade.crop.x
        height: shade.crop.height
    }
    Band {
        x: shade.crop.x + shade.crop.width
        y: shade.crop.y
        width: shade.width - x
        height: shade.crop.height
    }
}
