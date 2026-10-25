pragma ComponentBehavior: Bound

// The launcher activity: the field, and below it the mode its first character picks (apps and system results, calculator, emoji, clipboard).
import QtQuick
import qs.launcher.apps
import qs.launcher.calc
import qs.launcher.clipboard
import qs.launcher.emoji
import qs.launcher.parts
import qs.pill
import qs.services.launcher
import qs.services.state
import qs.ui
import "modes.js" as Modes

// The island as a launcher, 580 wide. It opens as the bare field listing
// the apps that already have a window and grows with what the query
// finds. `=` first calculates (and converts units), `:` picks an emoji,
// `>` opens the clipboard history; plain text searches apps and the
// system (Control center pages, quick toggles, session actions), with a
// calculator block on top when it reads as a sum. Each mode is its own
// body (one at a time, created with the launcher on screen); this view
// owns the field and routes the keys. Super+V opens it in clipboard mode
// with no `>` typed (IslaState.launcherMode); a chip or Backspace on the
// empty field lets that mode go.
Activity {
    id: launcher

    name: "launcher"
    priority: 100
    keyboard: true
    radius: 28
    onDismissRequested: IslaState.closeLauncher()

    readonly property var parsed: Modes.parse(field.text, IslaState.launcherMode)
    readonly property LauncherBody current: body.item as LauncherBody
    readonly property real bodyHeight: current ? current.contentHeight : 0

    implicitWidth: 580
    implicitHeight: 64 + (bodyHeight > 0 ? bodyHeight + 8 : 0)

    // The keys that move the selection: [in a list, in the emoji grid].
    // Up, Down, Tab, Shift+Tab; Ctrl+N/J and Ctrl+P/K too; the grid's
    // arrows walk it by cell and by row.
    readonly property var moves: ({
            [Qt.Key_Down]: [1, 8],
            [Qt.Key_Up]: [-1, -8],
            [Qt.Key_Tab]: [1, 1],
            [Qt.Key_Backtab]: [-1, -1],
            [Qt.Key_Right]: [0, 1],
            [Qt.Key_Left]: [0, -1]
        })
    readonly property var ctrlMoves: Object.assign({
        [Qt.Key_N]: [1, 8],
        [Qt.Key_J]: [1, 8],
        [Qt.Key_P]: [-1, -8],
        [Qt.Key_K]: [-1, -8]
    }, moves)

    // True when the key moved (or would move) the selection.
    function moveKey(event) {
        const pair = ((event.modifiers & Qt.ControlModifier) ? ctrlMoves : moves)[event.key];
        const delta = pair ? pair[launcher.parsed.mode === "emoji" ? 1 : 0] : 0;
        if (delta !== 0 && current)
            current.move(delta);
        return delta !== 0;
    }

    // Enter (Shift+Enter copies without pasting), Delete (a clipboard
    // item), Backspace on the empty field (out of a mode Super+V picked),
    // Escape.
    function actKey(event) {
        const k = event.key;
        if (k === Qt.Key_Escape)
            IslaState.closeLauncher();
        else if (k === Qt.Key_Return || k === Qt.Key_Enter)
            current?.activate((event.modifiers & Qt.ShiftModifier) !== 0);
        else if (k === Qt.Key_Delete && launcher.parsed.mode === "clip")
            current?.remove();
        else if (k === Qt.Key_Backspace && field.text === "" && IslaState.launcherMode !== "")
            IslaState.launcherMode = "";
        else
            return false;
        return true;
    }

    // A chip: the mode Super+V picked turns into its typed prefix first,
    // then the chip adds or drops its own. The text changes before the mode
    // lets go, so no other mode's body is built on the way.
    function pickChip(prefix) {
        const text = Modes.unpinned(field.text, IslaState.launcherMode);
        field.text = Modes.toggled(text, prefix);
        IslaState.launcherMode = "";
        field.focusText();
    }

    // Super+V on an open launcher switches it to clipboard mode, empty.
    Connections {
        target: IslaState

        function onLauncherModeChanged() {
            if (IslaState.launcherMode !== "" && launcher.shown)
                field.text = "";
        }
    }

    // A fresh open starts empty; coming back from under the pairing card or
    // the share picker (shownBefore) keeps the query and asks its sum again.
    // Hidden, the calculator stops: an Enter still waiting copies nothing.
    onShownChanged: {
        if (!shown) {
            Calculator.cancel();
            return;
        }
        if (!shownBefore)
            field.text = "";
        else if (launcher.parsed.mode === "calc" || Calculator.looksLikeMath(launcher.parsed.query))
            Calculator.ask(launcher.parsed.query);
        field.focusText();
    }

    Reveal {
        shown: launcher.shown
        delay: 40
        x: 8
        y: 8
        width: parent.width - 16
        height: 48
        fromScale: 0.97

        LauncherField {
            id: field

            anchors.fill: parent
            mode: launcher.parsed.mode
            onKeyPressed: event => {
                if (launcher.moveKey(event) || launcher.actKey(event))
                    event.accepted = true;
            }
            onChipClicked: prefix => launcher.pickChip(prefix)
            onTextChanged: if (field.text !== "")
                SuperTap.typed()
        }
    }

    Reveal {
        id: reveal

        shown: launcher.shown && launcher.bodyHeight > 0
        delay: 90
        x: 8
        y: 64
        width: parent.width - 16
        height: launcher.bodyHeight
        fromScale: 0.98
        transformOrigin: Item.Top

        Loader {
            id: body

            width: parent.width
            // Kept through the fade out, so the body leaves with its content.
            active: launcher.shown || reveal.visible
            sourceComponent: {
                switch (launcher.parsed.mode) {
                case "calc":
                    return calcBody;
                case "emoji":
                    return emojiBody;
                case "clip":
                    return clipBody;
                default:
                    return appsBody;
                }
            }
        }
    }

    Component {
        id: appsBody

        AppsBody {
            query: launcher.parsed.query
            live: launcher.shown
        }
    }

    Component {
        id: calcBody

        CalcBody {
            query: launcher.parsed.query
        }
    }

    Component {
        id: emojiBody

        EmojiBody {
            query: launcher.parsed.query
        }
    }

    Component {
        id: clipBody

        ClipBody {
            query: launcher.parsed.query
        }
    }
}
