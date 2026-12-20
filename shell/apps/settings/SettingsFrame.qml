pragma ComponentBehavior: Bound
// The Settings app's frame: the sidebar, the section's heading, its page scrolling under it, the toast, and the keys that walk them.
import QtQuick
import qs.apps.settings.host
import qs.apps.settings.side
import qs.control.parts
import qs.panel.hub
import qs.services.island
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
    readonly property alias fadeMask: fade

    function toast(text, actionLabel, act) {
        toastItem.show(text, actionLabel, act);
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

    focus: true
    Keys.onEscapePressed: SettingsApp.close()

    Connections {
        target: frame.Window.window
        enabled: frame.app.shown

        function onActiveFocusItemChanged() {
            flick.follow(frame.Window.window.activeFocusItem);
        }
    }

    HubKeys {
        id: keys

        focus: true
        sections: [keys.group("side", 1 + frame.app.all.length, 1, i => frame.app.pickSide(i))].concat((flick.pageItem?.allSections ?? []).filter(s => s !== undefined))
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
            onMenuRequested: (id, item, x, y) => sideMenu.popup(id, item, x, y)
        }
    }

    Item {
        id: main

        x: 252
        width: parent.width - x
        height: parent.height

        SectionHeading {
            x: 28
            y: 24
            width: flick.width
            shown: frame.app.shown
            title: frame.app.current.title
            sub: frame.app.current.sub ?? ""
            reserved: also.visible ? also.width + 12 : 0
        }

        FadeMask {
            id: fade

            x: 28
            y: 80
            width: flick.width
            height: flick.height
        }

        AlsoInControl {
            id: also

            anchors.right: flick.right
            y: 24
            section: frame.app.current
            onOpened: page => ControlCenter.open(frame.app.deck, page)
        }

        SectionScroll {
            id: flick

            x: 28
            y: 80
            width: Math.min(640, main.width - 56)
            height: main.height - y
            pages: frame.pages.map
            section: frame.app.section
            shown: frame.app.shown
            edge: main
            mask: frame.fadeMask
        }

        CardToast {
            id: toastItem

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20
        }
    }

    SideMenu {
        id: sideMenu

        app: frame.app
        frame: frame
    }
}
