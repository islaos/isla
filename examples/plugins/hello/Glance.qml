pragma ComponentBehavior: Bound

// The hello glance: the last greeting in the pill and the expanded Home, and a card to greet again.
import QtQuick
import qs.plugin

PluginGlance {
    id: glance

    property string text: "Say hello"

    label: "Hello"
    glyph: "\u{F1CB}"

    Connections {
        target: glance.plugin?.helper ?? null

        function onMessage(message) {
            if (message.event === "greeting")
                glance.text = message.text;
        }
    }

    row: Component {
        PluginRow {
            implicitWidth: line.implicitWidth + 28

            PluginLabel {
                id: line

                anchors.centerIn: parent
                text: glance.text
            }
        }
    }
    expanded: Component {
        Item {
            implicitWidth: module.width
            implicitHeight: 32

            PluginLabel {
                id: module

                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 150)
                elide: Text.ElideRight
                text: glance.text
            }
        }
    }
    mini: Component {
        PluginLabel {
            height: 32
            verticalAlignment: Text.AlignVCenter
            text: glance.text
        }
    }
    card: Component {
        PluginCard {
            id: card

            PluginHead {
                glyph: glance.glyph
                title: glance.text
                sub: "From the hello plugin's helper"
                onFold: card.closeRequested()
            }
        }
    }

    // Home's widget: the greeting at S and Wide.
    sizes: ["S", "Wide"]
    widget: Component {
        Item {
            property string size

            PluginLabel {
                anchors.centerIn: parent
                width: parent.width - 16
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                bold: true
                size: parent.size === "S" ? 13 : 16
                text: glance.text
            }
        }
    }

    function actions(entry) {
        return [
            {
                label: "Greet the world",
                glyph: glance.glyph,
                run: () => glance.plugin.helper.request("greet", {
                        who: "world"
                    })
            }
        ];
    }
}
