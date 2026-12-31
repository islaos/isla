pragma ComponentBehavior: Bound
// Spotify setup card: no client id (three steps and the values to copy), signed out, waiting on the browser, sign-in errors and an ended session.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import qs.apps.spotify.setup.parts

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
            out.push({
                danger: false,
                glyph: Icons.lockOutline,
                text: qsTrId("spotify.setupCard.yourSessionEndedSignIn")
            });
        if (shownStage === "signedOut" && Spotify.authError !== "")
            out.push({
                danger: true,
                glyph: Icons.alert,
                text: Spotify.authError
            });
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

            SetupHead {
                width: parent.width
                stage: setup.shownStage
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

            SetupWaiting {
                width: parent.width
                visible: setup.shownStage === "authorizing"
            }

            SetupNotes {
                width: column.width
                model: setup.lines
            }

            Row {
                topPadding: 4
                spacing: 8

                SetupPill {
                    filled: true
                    text: setup.shownStage === "unconfigured" ? qsTrId("spotify.setupCard.openTheDashboard") : setup.shownStage === "authorizing" ? qsTrId("spotify.setupCard.openThePageAgain") : qsTrId("spotify.setupCard.signInWithSpotify")
                    onClicked: setup.primary()
                }
                SetupPill {
                    text: setup.shownStage === "authorizing" ? qsTrId("spotify.setupCard.cancel") : qsTrId("spotify.setupCard.close")
                    hint: "Esc" // i18n: not text
                    onClicked: setup.back()
                }
            }
        }
    }
}
