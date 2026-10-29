// The Settings app's frame: the sidebar, the section's heading, its page scrolling under it, the toast, and the keys that walk them.
import QtQuick
import qs.apps.settings.host
import qs.apps.settings.side
import qs.control.parts
import qs.panel.hub
import qs.services.state
import qs.ui
import qs.ui.scroll

// HANDOFF "Slice 15": the sidebar 240 wide at 12 in; main padding 24 32,
// the heading 24 bold on a 32 line, 20 above the page, pages at most 640
// wide. The sidebar and heading reveal like Calendar's frame (AppFrame).
// Keys (HubKeys): the sidebar's section "side" (Close, then the sections:
// Up and Down, Enter), then the page's sections; Esc closes the app. A
// control Tab reaches (the island settings' own) scrolls into view.
FocusScope {
    id: frame

    required property var app
    required property var pages

    readonly property alias keys: keys

    function toast(text) {
        toastItem.show(text);
    }

    // A new section starts at its top; picked from the sidebar with the
    // keys, the ring stays there.
    function sectionChanged() {
        flick.contentY = 0;
        toastItem.hide();
        if (keys.indexIn("side") < 0)
            keys.reset();
    }

    function shownChanged(shown) {
        toastItem.hide();
        if (shown)
            keys.forceActiveFocus();
    }

    function follow(item) {
        let up = item;
        while (up && up !== flick.contentItem)
            up = up.parent;
        if (!up)
            return;
        const top = item.mapToItem(flick.contentItem, 0, 0).y - 12;
        const bottom = top + item.height + 24;
        if (top < flick.contentY)
            flick.contentY = Math.max(0, top);
        else if (bottom > flick.contentY + flick.height)
            flick.contentY = Math.min(flick.contentHeight - flick.height, bottom - flick.height);
    }

    focus: true
    Keys.onEscapePressed: SettingsApp.close()

    Connections {
        target: frame.Window.window
        enabled: frame.app.shown

        function onActiveFocusItemChanged() {
            frame.follow(frame.Window.window.activeFocusItem);
        }
    }

    HubKeys {
        id: keys

        focus: true
        sections: [keys.group("side", 1 + frame.app.all.length, 1, i => frame.app.pickSide(i))].concat((stage.pageItem?.allSections ?? []).filter(s => s !== undefined))
        onEscapePressed: SettingsApp.close()
    }

    Reveal {
        x: 12
        y: 12
        width: 240
        height: parent.height - 24
        shown: frame.app.shown
        delay: 60
        inDuration: 340
        fromScale: 0.97
        transformOrigin: Item.Left

        Sidebar {
            anchors.fill: parent
            groups: frame.app.groups
            current: frame.app.section
            focusIndex: keys.indexIn("side")
            onPicked: id => frame.app.go(id)
            onCloseRequested: SettingsApp.close()
        }
    }

    Item {
        id: main

        x: 252
        width: parent.width - x
        height: parent.height

        Reveal {
            x: 32
            y: 24
            width: flick.width
            height: 32
            shown: frame.app.shown
            delay: 80
            fromScale: 0.97
            transformOrigin: Item.Left

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: frame.app.current.title
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(24)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
        }

        Flickable {
            id: flick

            x: 32
            y: 24 + 32 + 20
            width: Math.min(640, main.width - 64)
            height: main.height - y
            contentWidth: width
            contentHeight: stage.implicitHeight + 24
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            clip: true

            PageStage {
                id: stage

                width: flick.width
                pages: frame.pages.map
                section: frame.app.section
                shown: frame.app.shown
            }

            EdgeScroll {
                edge: main
            }
        }

        CardToast {
            id: toastItem

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20
        }
    }
}
