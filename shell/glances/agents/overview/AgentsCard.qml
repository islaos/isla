pragma ComponentBehavior: Bound

// The agents overview: every agent that runs, waits or finished unseen (a subagent only while it waits), in Waiting, Running and Done, with Open Paseo.
import QtQuick
import qs.glances.agents.live
import qs.glances.kit
import qs.glances.parts
import qs.services.paseo
import qs.services.state
import qs.ui
import qs.ui.scroll

// 520 wide, at most 540 tall (the list scrolls), padding 14 12 12. The
// head ("Agents" and the summary), then the sections of
// Agents.sections, each a 12 px bold label over its rows (AgentLine),
// and the 40 px Open Paseo button. A waiting row opens its prompt's
// card in place; any other row, and Open Paseo, go to Paseo's window
// and close the card. Esc closes it.
GlanceCard {
    id: card

    readonly property real pad: 12
    readonly property real listHeight: Math.min(list.contentHeight, 540 - 14 - head.height - 10 - 12 - footer.height - 12)

    implicitWidth: 520
    implicitHeight: 14 + head.height + 10 + listHeight + 12 + footer.height + 12
    radius: 28

    onShownChanged: if (shown)
        forceActiveFocus()
    Keys.onEscapePressed: card.closeRequested()

    Reveal {
        anchors.fill: parent
        shown: card.shown
        delay: 60

        CardHead {
            id: head

            x: card.pad
            y: 14
            width: card.width - 2 * card.pad
            glyph: String.fromCodePoint(0xF06A9)
            title: "Agents"
            sub: Agents.summary
            back: card.fromPanel
            onFold: card.closeRequested()
        }

        Flickable {
            id: list

            x: card.pad
            y: head.y + head.height + 10
            width: card.width - 2 * card.pad
            height: card.listHeight
            contentHeight: column.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: column

                width: list.width
                spacing: 6

                Label {
                    visible: Agents.sections.length === 0
                    width: parent.width
                    topPadding: 10
                    bottomPadding: 10
                    horizontalAlignment: Text.AlignHCenter
                    size: 13
                    color: Theme.inkDim
                    text: "No agents are running. Start one from Paseo"
                }

                Repeater {
                    model: Agents.sections

                    delegate: Column {
                        id: section

                        required property var modelData

                        width: column.width
                        spacing: 6

                        Label {
                            leftPadding: 6
                            topPadding: 4
                            size: 12
                            bold: true
                            color: Theme.inkDim
                            text: section.modelData.name
                        }

                        Repeater {
                            model: section.modelData.rows

                            delegate: AgentLine {
                                required property var modelData

                                agent: modelData.agent
                                parentTitle: modelData.parent
                                onReview: p => Agents.openPrompt(card.deck, p)
                                onOpened: agentId => {
                                    Paseo.open(agentId);
                                    card.closeRequested();
                                }
                            }
                        }
                    }
                }
            }

            EdgeScroll {}
        }

        Rectangle {
            id: footer

            x: card.pad
            y: list.y + list.height + 12
            width: card.width - 2 * card.pad
            height: 40
            radius: 16
            color: open.containsMouse ? Theme.raisedHigh : Theme.raised

            Row {
                anchors.centerIn: parent
                spacing: 8

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 16
                    color: Theme.accent
                    text: String.fromCodePoint(0xF03CC)
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 13.5
                    bold: true
                    text: "Open Paseo"
                }
            }

            MouseArea {
                id: open

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Paseo.openApp();
                    card.closeRequested();
                }
            }
        }
    }
}
