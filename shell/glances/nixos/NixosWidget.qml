pragma ComponentBehavior: Bound

// The NixOS widget: the switch's state and last result; starting one stays on the card, as in the quick actions.
import QtQuick
import qs.glances.parts.widget
import qs.services.nixos
import qs.services.state
import qs.ui
import "words.js" as Words

SizedWidget {
    id: widget

    smallForm: Component {
        TileStat {
            glyph: Words.glyph(NixSwitch, Theme.glyph)
            glyphColor: NixSwitch.shown ? Theme[Words.tone(NixSwitch)] : Theme.accent
            value: NixSwitch.shown ? Words.title(NixSwitch) : "NixOS" // i18n: not text
            title: NixSwitch.shown ? "NixOS" : Words.last(NixSwitch) // i18n: not text
        }
    }

    wideForm: Component {
        WideLine {
            glyph: Words.glyph(NixSwitch, Theme.glyph)
            glyphColor: NixSwitch.shown ? Theme[Words.tone(NixSwitch)] : Theme.accent
            title: Words.title(NixSwitch)
            sub: Words.sub(NixSwitch)

            CircleButton {
                diameter: 32
                visible: NixSwitch.cancellable
                glyph: Theme.glyph.close
                label: qsTrId("glances.nixosWidget.cancelSwitch")
                onClicked: NixSwitch.cancel()
            }
        }
    }
}
