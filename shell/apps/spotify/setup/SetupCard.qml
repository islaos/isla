// Spotify setup card: no client id, signed out, or waiting on the browser, one action each.
import QtQuick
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
            CopyableFacts {
                width: parent.width
                visible: setup.stage === "unconfigured"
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

                SetupPill {
                    filled: true
                    text: setup.stage === "unconfigured" ? "Open the dashboard"
                        : setup.stage === "authorizing" ? "Open the page again"
                        : "Sign in with Spotify"
                    onClicked: setup.primary()
                }
                SetupPill {
                    visible: setup.stage === "authorizing"
                    text: "Cancel"
                    hint: "Esc"
                    onClicked: Spotify.cancelLogin()
                }
            }
        }
    }
}
