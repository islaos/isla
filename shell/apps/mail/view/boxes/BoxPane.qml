pragma ComponentBehavior: Bound

// The left pane: the account switcher, Inbox with its categories, the system boxes and labels, the account's problem and Notifications; a 52 px rail while reading.
import QtQuick
import qs.apps.mail
import qs.services.state
import qs.ui
import qs.ui.motion
import qs.ui.scroll
import "box-items.js" as Items
import "../kit/glyphs.js" as G

Item {
    id: pane

    // The view's MailState.
    required property var mail
    required property string screenName
    property bool rail: false

    readonly property var items: Items.rows(MailStore.boxes, MailStore.categories)
    readonly property var current: MailStore.view || {}

    function isCurrent(item) {
        return !current.query && item.box === current.box && (rail || item.category === (current.category || ""));
    }

    AccountSwitch {
        id: accounts

        width: parent.width
        visible: (MailStore.accounts || []).length > 1
        rail: pane.rail
    }

    Flickable {
        id: flick

        anchors.top: accounts.visible ? accounts.bottom : parent.top
        anchors.topMargin: accounts.visible ? 8 : 0
        anchors.bottom: foot.top
        anchors.bottomMargin: 8
        width: parent.width
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list

            width: flick.width
            spacing: 1

            Repeater {
                model: pane.items.filter(i => !pane.rail || i.kind === "box")

                Loader {
                    id: slot

                    required property var modelData

                    width: list.width
                    sourceComponent: modelData.kind === "labels" ? heading : boxRow

                    Component {
                        id: boxRow

                        BoxRow {
                            item: slot.modelData
                            rail: pane.rail
                            selected: pane.isCurrent(slot.modelData)
                            onClicked: pane.mail.triage.goBox(slot.modelData.box, slot.modelData.category)
                        }
                    }
                    Component {
                        id: heading

                        Text {
                            topPadding: 12
                            bottomPadding: 4
                            leftPadding: 12
                            text: slot.modelData.name
                            textFormat: Text.PlainText
                            font.family: Theme.font
                            font.pixelSize: Theme.fs(11.5)
                            color: Theme.inkFaint
                            renderType: Theme.textRendering
                        }
                    }
                }
            }
        }

        EdgeScroll {}
    }

    Column {
        id: foot

        anchors.bottom: parent.bottom
        width: parent.width
        spacing: 6

        AccountNote {
            width: parent.width
            rail: pane.rail
        }
        Rectangle {
            width: parent.width
            height: 34
            radius: 17
            color: settingsMouse.containsMouse ? Theme.fill : Qt.alpha(Theme.fill, 0)

            Accessible.role: Accessible.Button
            Accessible.name: qsTrId("mail.boxPane.notificationsSettings")

            Glyph {
                id: bell

                x: pane.rail ? (parent.width - width) / 2 : 10
                width: 20
                anchors.verticalCenter: parent.verticalCenter
                text: G.bell
                size: 16
                color: Theme.inkDim
            }
            Text {
                anchors.left: bell.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                visible: !pane.rail
                text: qsTrId("mail.boxPane.notifications")
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            MotionArea {
                id: settingsMouse

                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: MailStore.openSettings(pane.screenName)
            }
        }
    }
}
