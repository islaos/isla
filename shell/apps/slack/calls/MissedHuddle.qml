// The "Missed huddle" notification: a banner whose Open shows Slack.
import QtQuick
import Quickshell.Io
import qs.services.state

QtObject {
    id: root

    // Like WebApp.present: Slack's name and desktop entry, so the island
    // groups it with Slack's banners. No picture: the caller's avatar is
    // a remote URL and notify-send takes files only.
    function notify(gone) {
        const where = gone.channel !== "" ? qsTrId("slack.missedHuddle.in").arg(gone.channel) : "";
        const body = [gone.from.name, where].filter(part => part !== "").join(" ");
        const sender = sending.createObject(root, {
            command: ["notify-send", "--app-name=Slack", "--hint=string:desktop-entry:isla-slack", "--action=default=" + qsTrId("slack.missedHuddle.open"), "--", qsTrId("slack.missedHuddle.missedHuddle"), body] // i18n: not text
        });
        sender.running = true;
    }

    // notify-send prints the action's name when it is invoked and exits
    // once the notification is closed either way.
    property Component sending: Component {
        Process {
            id: sender

            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "default")
                        IslaState.openWebApp("slack");
                    sender.destroy();
                }
            }
        }
    }
}
