// The NixOS card's log panel: the switch's last 500 lines in monospace, selectable, following the end until scrolled up, with a button back to the end.
import QtQuick
import qs.control.parts as Control
import qs.services.nixos
import qs.services.state
import qs.ui.scroll

// 208 tall (12 lines of 11 px monospace), radius 14, `input`, padding 8
// 12. The text is SwitchLog's, plain and cleaned, set only when the file
// changed (at most 4 times a second): nothing runs per frame. It follows
// the end; a scroll that leaves the end stops that, and then, or while a
// selection is held, new text waits so the lines under the pointer stay
// put. Reaching the end again, or the arrowDown button, follows again.
// The panel holds SwitchLog (`hold`) while it exists.
Rectangle {
    id: panel

    property bool pending: false

    implicitHeight: 208
    radius: 14
    color: Theme.input
    clip: true

    Component.onCompleted: {
        SwitchLog.hold(true);
        apply();
    }
    Component.onDestruction: SwitchLog.hold(false)

    function apply() {
        if (!flick.follow || edit.selectedText !== "") {
            pending = true;
            return;
        }
        pending = false;
        edit.text = SwitchLog.text;
    }

    function resume() {
        flick.follow = true;
        if (pending)
            apply();
        flick.toEnd();
    }

    Connections {
        target: SwitchLog

        function onTextChanged() {
            panel.apply();
        }
    }

    Flickable {
        id: flick

        // Sticks to the end as the text grows.
        property bool follow: true

        function toEnd() {
            contentY = Math.max(0, contentHeight - height);
        }

        anchors.fill: parent
        contentWidth: width
        contentHeight: edit.implicitHeight + 16
        boundsBehavior: Flickable.StopAtBounds
        onContentHeightChanged: {
            if (follow)
                toEnd();
        }
        onHeightChanged: {
            if (follow)
                toEnd();
        }
        onMovementEnded: follow = atYEnd
        onAtYEndChanged: {
            if (atYEnd && !follow && !moving)
                panel.resume();
        }

        TextEdit {
            id: edit

            x: 12
            y: 8
            width: flick.width - 24
            readOnly: true
            selectByMouse: true
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.WrapAnywhere
            font.family: Theme.mono
            font.pixelSize: Theme.fs(11)
            color: Theme.inkDim
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            renderType: Theme.textRendering
            Accessible.name: qsTrId("glances.logPanel.switchLog")
            onSelectedTextChanged: {
                if (selectedText === "" && panel.pending)
                    panel.apply();
            }
        }

        EdgeScroll {}
    }

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 8
        width: 32
        height: 32
        radius: 16
        color: Theme.raised
        visible: !flick.follow

        Control.RoundButton {
            glyph: Theme.glyph.arrowDown
            label: qsTrId("glances.logPanel.followTheEnd")
            onClicked: panel.resume()
        }
    }
}
