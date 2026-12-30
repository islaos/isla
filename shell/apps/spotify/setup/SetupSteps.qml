pragma ComponentBehavior: Bound
// The three numbered steps of the unconfigured setup card: create the app, add the redirect URI, save the client id.
import QtQuick
import qs.services.state

Column {
    id: steps

    spacing: 6

    Repeater {
        model: [
            {
                text: qsTr("Create an app in the Spotify dashboard with <b>Web API</b> ticked."),
                code: ""
            },
            {
                text: qsTr("Add the redirect URI below to the app."),
                code: ""
            },
            {
                text: qsTr("Save its client ID in the file below as"),
                code: "{\"client_id\": \"\u2026\"}" // i18n: not text
            }
        ]

        delegate: Row {
            id: step

            required property int index
            required property var modelData

            spacing: 10

            Rectangle {
                width: 20
                height: 20
                radius: 10
                color: Theme.fill

                Text {
                    anchors.centerIn: parent
                    text: step.index + 1
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    font.weight: Font.Bold
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
            Row {
                spacing: 4

                Text {
                    width: step.modelData.code === "" ? steps.width - 30 : implicitWidth
                    wrapMode: Text.WordWrap
                    textFormat: Text.StyledText
                    text: step.modelData.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    lineHeight: Math.round(20 * Theme.text)
                    lineHeightMode: Text.FixedHeight
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                Rectangle {
                    visible: step.modelData.code !== ""
                    y: 1
                    width: code.implicitWidth + 10
                    height: 18
                    radius: 5
                    color: Theme.fill

                    Text {
                        id: code

                        anchors.centerIn: parent
                        text: step.modelData.code
                        font.family: "monospace"
                        font.pixelSize: Theme.fs(12)
                        color: Theme.ink
                        renderType: Theme.textRendering
                    }
                }
            }
        }
    }
}
