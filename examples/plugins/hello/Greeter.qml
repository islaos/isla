pragma ComponentBehavior: Bound

// A view of the plugin's own: a name to greet, sent with Enter.
import QtQuick
import qs.plugin

PluginView {
    id: view

    label: plugin?.tr("manifest.name") ?? ""

    content: Component {
        FocusScope {
            implicitWidth: 360
            implicitHeight: 96

            PluginLabel {
                id: title

                x: 24
                y: 18
                bold: true
                text: view.plugin.tr("whom")
            }

            TextInput {
                id: field

                anchors.top: title.bottom
                anchors.topMargin: 10
                x: 24
                width: parent.width - 48
                focus: true
                clip: true
                color: PluginTheme.ink
                font.family: PluginTheme.font
                font.pixelSize: PluginTheme.fontSize(16)
                Accessible.name: title.text
                onAccepted: {
                    view.plugin.helper.request("greet", {
                        who: text
                    });
                    view.plugin.close();
                }
            }
        }
    }
}
