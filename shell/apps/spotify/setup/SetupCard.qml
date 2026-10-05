// Spotify setup card: no client id, signed out, or waiting on the browser, one action each.
import QtQuick
import Quickshell
import qs.apps.spotify
import qs.services.state
import qs.ui

// Everything before the player: no client id yet, signed out, or waiting
// on the browser. One sentence of direction and one action per state;
// Enter does the action, Esc backs out.
Item {
    id: setup

    property bool shown: false
    readonly property string stage: Spotify.authState
    readonly property int pad: 22
    property string copied: ""

    signal close

    implicitHeight: column.implicitHeight + 2 * pad

    function primary() {
        if (stage === "unconfigured")
            Qt.openUrlExternally("https://developer.spotify.com/dashboard");
        else if (stage === "signedOut")
            Spotify.login();
        else if (stage === "authorizing")
            Spotify.reopenAuthPage();
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            primary();
            return true;
        }
        if (event.key === Qt.Key_Escape) {
            if (stage === "authorizing")
                Spotify.cancelLogin();
            else
                setup.close();
            return true;
        }
        return false;
    }

    function copy(text) {
        Quickshell.clipboardText = text;
        copied = text;
        copiedTimer.restart();
    }

    Timer {
        id: copiedTimer

        interval: 1600
        onTriggered: setup.copied = ""
    }

    Reveal {
        shown: setup.shown
        delay: 60
        x: setup.pad
        y: setup.pad
        width: setup.width - 2 * setup.pad
        height: column.implicitHeight
        transformOrigin: Item.Top

        Column {
            id: column

            width: parent.width
            spacing: 12

            Row {
                spacing: 10

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 22
                    color: Theme.accent
                    text: Icons.spotify
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: setup.stage === "unconfigured" ? "Set up Spotify"
                        : setup.stage === "authorizing" ? "Finish in your browser"
                        : "Connect Spotify"
                    font.family: Theme.font
                    font.pixelSize: 17
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                lineHeight: 1.2
                text: setup.stage === "unconfigured"
                    ? "Create an app in the Spotify developer dashboard with the Web API, add this redirect URI, then save the app's client ID in the file below as {\"client_id\": \"\u2026\"}."
                    : setup.stage === "authorizing"
                    ? "Approve Isla on the Spotify page that just opened. This card moves on by itself."
                    : "Sign in once in your browser. Isla stays signed in after that."
                font.family: Theme.font
                font.pixelSize: 13
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }

            // The two values the dashboard and the file need, click to copy.
            Rectangle {
                width: parent.width
                height: facts.implicitHeight + 8
                radius: 14
                color: Theme.fill
                visible: setup.stage === "unconfigured"

                Column {
                    id: facts

                    y: 4
                    width: parent.width

                    Repeater {
                        model: [
                            { label: "Redirect URI", value: Spotify.redirectUri },
                            { label: "Client ID file", value: Spotify.configPath.replace(Quickshell.env("HOME"), "~") }
                        ]

                        delegate: Item {
                            id: fact

                            required property var modelData

                            width: facts.width
                            height: 32

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                anchors.leftMargin: 4
                                anchors.rightMargin: 4
                                radius: 11
                                color: Theme.fillHover
                                opacity: factMouse.containsMouse ? 1 : 0
                            }
                            Text {
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: fact.modelData.label
                                font.family: Theme.font
                                font.pixelSize: 12
                                color: Theme.inkDim
                                renderType: Text.NativeRendering
                            }
                            Text {
                                x: 108
                                width: parent.width - x - 64
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideMiddle
                                text: fact.modelData.value
                                font.family: Theme.font
                                font.pixelSize: 13
                                color: Theme.ink
                                renderType: Text.NativeRendering
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: setup.copied === fact.modelData.value ? "Copied" : "Copy"
                                font.family: Theme.font
                                font.pixelSize: 12
                                color: setup.copied === fact.modelData.value ? Theme.accent : Theme.inkFaint
                                renderType: Text.NativeRendering
                            }
                            MouseArea {
                                id: factMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: setup.copy(fact.modelData.value)
                                Accessible.role: Accessible.Button
                                Accessible.name: "Copy " + fact.modelData.label
                            }
                        }
                    }
                }
            }

            Row {
                spacing: 6
                visible: Spotify.authError !== "" && setup.stage === "signedOut"
                width: parent.width

                Glyph {
                    size: 13
                    color: Theme.danger
                    text: Icons.alert
                }
                Text {
                    width: parent.width - 19
                    wrapMode: Text.WordWrap
                    text: Spotify.authError
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.danger
                    renderType: Text.NativeRendering
                }
            }

            Row {
                spacing: 8

                Pill {
                    filled: true
                    text: setup.stage === "unconfigured" ? "Open the dashboard"
                        : setup.stage === "authorizing" ? "Open the page again"
                        : "Sign in with Spotify"
                    onClicked: setup.primary()
                }
                Pill {
                    visible: setup.stage === "authorizing"
                    text: "Cancel"
                    hint: "Esc"
                    onClicked: Spotify.cancelLogin()
                }
            }
        }
    }

    component Pill: Item {
        id: pill

        property string text
        property string hint: filled ? "\u23ce" : ""
        property bool filled: false

        signal clicked

        width: content.implicitWidth + 32
        height: 34
        Accessible.role: Accessible.Button
        Accessible.name: text

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: pill.filled ? Theme.accent : (pillMouse.containsMouse ? Theme.fillHover : Theme.fill)
            scale: pillMouse.pressed ? 0.96 : 1

            Behavior on scale {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
        }

        Row {
            id: content

            anchors.centerIn: parent
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: pill.text
                font.family: Theme.font
                font.pixelSize: 14
                font.weight: Font.Bold
                color: pill.filled ? Theme.onAccent : Theme.ink
                renderType: Text.NativeRendering
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: pill.filled
                size: 13
                color: Qt.alpha(Theme.onAccent, 0.7)
                text: Theme.glyph.enter
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !pill.filled && pill.hint !== ""
                text: pill.hint
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.inkFaint
                renderType: Text.NativeRendering
            }
        }

        MouseArea {
            id: pillMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }
}
