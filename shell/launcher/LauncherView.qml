pragma ComponentBehavior: Bound

// The launcher activity: the field, and below it the mode its first character picks (apps and system results, calculator, emoji, clipboard).
import QtQuick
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

    name: "launcher" // i18n: not text
    priority: 100
    keyboard: true
    radius: 28
    onDismissRequested: IslaState.closeLauncher()

    readonly property var parsed: Modes.parse(field.text, IslaState.launcherMode)
    readonly property LauncherBody current: body.item as LauncherBody
    readonly property real bodyHeight: current ? current.contentHeight : 0

    implicitWidth: 580
    implicitHeight: 64 + (bodyHeight > 0 ? bodyHeight + 8 : 0)

    LauncherKeys {
        id: keys

        current: launcher.current
        mode: launcher.parsed.mode
        fieldEmpty: field.text === ""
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

    // A result's right-click menu, at the pointer; Esc closes it first.
    function popupAt(list, row, x, y) {
        const p = row.mapToItem(menu, x, y);
        menu.popup(p.x, p.y, list);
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
                if (keys.moveKey(event) || keys.actKey(event))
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

        ModeBody {
            id: body

            width: parent.width
            mode: launcher.parsed.mode
            query: launcher.parsed.query
            live: launcher.shown
            // Kept through the fade out, so the body leaves with its content.
            active: launcher.shown || reveal.visible
            onMenuRequested: (list, row, x, y) => launcher.popupAt(list, row, x, y)
        }
    }

    ContextMenu {
        id: menu

        anchors.fill: parent
        z: 10
        onClosed: field.focusText()
    }
}
