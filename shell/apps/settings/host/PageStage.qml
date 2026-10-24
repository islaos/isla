pragma ComponentBehavior: Bound

// The Settings app's page area: only the section on screen exists (the one leaving lingers for its reveal out), each page built by its Component with the app's PageHost as its view.
import QtQuick

// As ControlView's pages: a Loader per section, active while it is the
// one on screen and for 160 ms after it leaves, so its groups fade out
// while the next page's reveal in; a hidden app holds no page at all.
// `pageItem` is the page on screen, for its keyboard sections and height.
Item {
    id: stage

    // { sectionId: Component }; each sets its page's `view`.
    property var pages: ({})
    property string section
    property bool shown: false

    property var pageItem: null

    implicitHeight: (pageItem as Item)?.implicitHeight ?? 0

    Repeater {
        model: Object.keys(stage.pages)

        delegate: Loader {
            id: slot

            required property string modelData
            readonly property bool live: stage.shown && stage.section === modelData
            property bool lingering: false

            width: stage.width
            active: live || lingering
            sourceComponent: stage.pages[modelData]
            onLiveChanged: {
                lingering = !live;
                if (!live)
                    linger.restart();
            }
            onLoaded: item.shown = Qt.binding(() => slot.live)

            Binding {
                when: slot.live && slot.item !== null
                target: stage
                property: "pageItem"
                value: slot.item
            }

            Timer {
                id: linger

                interval: 160
                onTriggered: slot.lingering = false
            }
        }
    }
}
