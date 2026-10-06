pragma ComponentBehavior: Bound
// Spotify setup card: no client id (three steps and the values to copy), signed out, waiting on the browser, sign-in errors and an ended session.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

// Everything before the player, 460 wide (radius 28, pad 22). One sentence
// of direction and one primary action per stage; Enter does it, Esc backs
// out or cancels. When the stage changes while shown, the old content
// leaves (130 ms), then the new one reveals in place and the island only
// springs its height.
Item {
    id: setup

    property bool shown: false
    readonly property string stage: Spotify.authState
    // The stage on screen: follows `stage` once the old content has left.
    property string shownStage: stage
    readonly property int pad: 22
    readonly property var lines: {
        const out = [];
        if (shownStage === "signedOut" && Spotify.authReason === "expired")
            out.push({ danger: false, glyph: Icons.lockOutline, text: "Your session ended. Sign in again." });
        if (shownStage === "signedOut" && Spotify.authError !== "")
            out.push({ danger: true, glyph: Icons.alert, text: Spotify.authError });
        return out;
    }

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

    function back() {
        if (stage === "authorizing")
            Spotify.cancelLogin();
        else
            setup.close();
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            primary();
            return true;
        }
        if (event.key === Qt.Key_Escape) {
            back();
            return true;
        }
        return false;
    }

    onStageChanged: {
        if (stage === "ready")
            return;
        if (!shown || Theme.reducedMotion) {
            shownStage = stage;
            return;
        }
        swap.restart();
    }

    // Out with the old content, then in with the new.
    Timer {
        id: swap

        interval: 140
        onTriggered: setup.shownStage = setup.stage
    }

    Reveal {
        shown: setup.shown && !swap.running
        delay: 60
        x: setup.pad
        y: setup.pad
        width: setup.width - 2 * setup.pad
        height: column.implicitHeight
        fromScale: 0.98
        transformOrigin: Item.Top

        Column {
            id: column

            width: parent.width
            spacing: 12

            Row {
                height: 26
                spacing: 10

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 22
                    color: Theme.accent
                    text: Icons.spotify
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: setup.shownStage === "unconfigured" ? "Set up Spotify"
                        : setup.shownStage === "authorizing" ? "Finish in your browser"
                        : "Connect Spotify"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(17)
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                lineHeight: Math.round(18 * Theme.text)
                lineHeightMode: Text.FixedHeight
                text: setup.shownStage === "unconfigured" ? "Isla talks to Spotify through an app of your own. Three steps, once."
                    : setup.shownStage === "authorizing" ? "Approve Isla on the Spotify page that just opened. This card moves on by itself."
                    : "Sign in once in your browser. Isla stays signed in after that."
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }

            SetupSteps {
                width: parent.width
                visible: setup.shownStage === "unconfigured"
            }

            // The two values the dashboard and the file need, click to copy.
            CopyableFacts {
                width: parent.width
                visible: setup.shownStage === "unconfigured"
            }

            Item {
                width: parent.width
                height: 24
                visible: setup.shownStage === "authorizing"

                Spinner {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 18
                }
                Text {
                    x: 28
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Waiting for Spotify"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "listening on 127.0.0.1:" + Spotify.redirectPort
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.features: { "tnum": 1 }
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }

            Repeater {
                model: setup.lines

                delegate: Row {
                    id: line

                    required property var modelData

                    width: column.width
                    spacing: 6

                    Glyph {
                        height: 18
                        size: 13
                        color: line.modelData.danger ? Theme.danger : Theme.ink
                        text: line.modelData.glyph
                    }
                    Text {
                        width: line.width - 19
                        wrapMode: Text.WordWrap
                        lineHeight: Math.round(18 * Theme.text)
                        lineHeightMode: Text.FixedHeight
                        text: line.modelData.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(13)
                        color: line.modelData.danger ? Theme.danger : Theme.inkDim
                        renderType: Theme.textRendering
                    }
                }
            }

            Row {
                topPadding: 4
                spacing: 8

                SetupPill {
                    filled: true
                    text: setup.shownStage === "unconfigured" ? "Open the dashboard"
                        : setup.shownStage === "authorizing" ? "Open the page again"
                        : "Sign in with Spotify"
                    onClicked: setup.primary()
                }
                SetupPill {
                    text: setup.shownStage === "authorizing" ? "Cancel" : "Close"
                    hint: "Esc"
                    onClicked: setup.back()
                }
            }
        }
    }
}
