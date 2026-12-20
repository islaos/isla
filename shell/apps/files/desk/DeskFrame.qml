// The Desk's frame: places on the left; toolbar, content, jobs, status and pick bar in the middle; the shelf on the right.
import QtQuick
import qs.apps.files.browser
import qs.apps.files.jobs
import qs.apps.files.shelf
import qs.ui

Reveal {
    id: frame

    // The Desk (FilesView): its controllers, panels and sizes.
    required property var desk
    readonly property alias content: content
    readonly property alias pathBar: toolbar.pathBar
    readonly property alias pickBar: pickBar

    shown: desk.shown
    delay: 60
    inDuration: 340
    fromScale: 0.97
    transformOrigin: Item.Top

    Sidebar {
        id: sidebar

        width: frame.desk.sidebarWidth
        height: parent.height
        desk: frame.desk
    }

    Item {
        id: main

        // 12 after the sidebar, 4 short of the frame's right edge (the
        // mock's 800 wide column) and 2 past its bottom (status line at 640..670).
        x: sidebar.width + 12
        width: frame.width - x - 4 - (frame.desk.shelfOpen ? frame.desk.shelfWidth + 10 : 0)
        height: parent.height + 2

        DeskToolbar {
            id: toolbar

            width: parent.width
            desk: frame.desk
        }

        DeskContent {
            id: content

            anchors.top: toolbar.bottom
            anchors.topMargin: 10
            anchors.bottomMargin: 6
            anchors.bottom: jobs.top
            width: parent.width
            desk: frame.desk
        }

        JobStrip {
            id: jobs

            anchors.bottom: status.top
            width: parent.width
        }

        StatusLine {
            id: status

            anchors.bottom: pickBar.top
            width: parent.width
            desk: frame.desk
        }

        PickBar {
            id: pickBar

            anchors.bottom: parent.bottom
            width: parent.width
            desk: frame.desk
        }
    }

    ShelfPanel {
        anchors.right: parent.right
        width: frame.desk.shelfWidth
        height: parent.height
        visible: frame.desk.shelfOpen
        desk: frame.desk
    }
}
