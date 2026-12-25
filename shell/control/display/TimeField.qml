// A time of day field for night light's custom schedule: a dim label, then "21:00" in a small fill box that takes typing, the wheel, or the hub keys' Left and Right.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.services.display

// HANDOFF "Slice 5", Custom: fields 32 high, radius 12, `fill`. Typing
// commits on Enter or when the field loses focus (a time it cannot read
// goes back to the saved one); a wheel notch and step() move it 15 minutes.
// `picked(hm)` asks the owner to store it.
Row {
    id: field

    property string label
    property string value: "21:00"
    property bool focused: false

    signal picked(string hm)
    signal done

    function step(dir) {
        picked(NightLight.shifted(value, 15 * dir));
    }

    // Typing from the keyboard: the field takes the focus, its time selected.
    function edit() {
        input.forceActiveFocus();
        input.selectAll();
    }

    spacing: 8

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: field.label
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Rectangle {
        width: 72
        height: 32
        radius: 12
        color: Theme.fill
        border.width: input.activeFocus ? 2 : 0
        border.color: Theme.accent

        Accessible.role: Accessible.EditableText
        Accessible.name: field.label + " " + field.value

        TextInput {
            id: input

            anchors.fill: parent
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            text: field.value
            maximumLength: 5
            validator: RegularExpressionValidator {
                regularExpression: /^[0-9]{0,2}:?[0-9]{0,2}$/
            }
            selectByMouse: true
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.features: {
                "tnum": 1
            }
            color: Theme.ink
            selectionColor: Theme.accentTint
            selectedTextColor: Theme.ink
            renderType: Theme.textRendering
            onEditingFinished: {
                const hm = NightLight.shifted(text, 0);
                if (hm !== "" && hm !== field.value)
                    field.picked(hm);
                text = Qt.binding(() => field.value);
            }
            Keys.onReturnPressed: field.done()
            Keys.onEnterPressed: field.done()
            Keys.onEscapePressed: {
                text = Qt.binding(() => field.value);
                field.done();
            }
            Keys.onUpPressed: field.step(1)
            Keys.onDownPressed: field.step(-1)
        }

        Ring {
            shown: field.focused && !input.activeFocus
            cornerRadius: 12
        }

        // One step per wheel notch (120): a touchpad's stream adds up to
        // notches; sideways scrolling moves nothing.
        WheelHandler {
            property real pending: 0

            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (pending * event.angleDelta.y < 0)
                    pending = 0;
                pending += event.angleDelta.y;
                const steps = pending > 0 ? Math.floor(pending / 120) : Math.ceil(pending / 120);
                if (steps !== 0) {
                    pending -= steps * 120;
                    field.step(steps);
                }
            }
        }
    }
}
