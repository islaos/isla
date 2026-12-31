pragma ComponentBehavior: Bound

// The Focus widget: whether the block is up, with the one action the glance's quick actions offer for that state.
import QtQuick
import qs.glances.parts.widget
import qs.services.focus
import qs.services.state
import qs.ui
import "actions.js" as Actions
import "words.js" as Words

SizedWidget {
    id: widget

    readonly property string mode: Words.state(Focus, FocusUnlock)
    // Null while there is nothing to do (off, outside its hours).
    readonly property var row: Actions.stateRow(Focus, FocusUnlock, Theme.glyph)
    readonly property color tone: Focus.active ? Theme.accent : Theme.ink

    smallForm: Component {
        TileStat {
            glyph: Theme.glyph.focus
            glyphColor: widget.tone
            value: Words.short(Focus, FocusUnlock)
            title: qsTrId("glances.focusWidget.focus")
        }
    }

    wideForm: Component {
        WideLine {
            glyph: Theme.glyph.focus
            glyphColor: widget.tone
            title: Words.title(Focus, FocusUnlock)
            sub: Words.blocked(Focus)

            CircleButton {
                diameter: 32
                visible: widget.row !== null
                glyph: widget.row?.glyph ?? ""
                label: widget.row?.label ?? ""
                onClicked: {
                    // Unlock waits 60 s: its card shows the count.
                    if (widget.mode === "on") // i18n: not text
                        FocusUnlock.start();
                    else
                        widget.row.run();
                }
            }
        }
    }
}
