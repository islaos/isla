// The base of a plugin's own view: the island grows into `content` and gives it the keyboard.
import QtQuick

PluginScreen {
    // Its implicit size is the island's, up to 720x480. Built when the view
    // opens, gone after it closes.
    property Component content: null
    property real radius: 28
}
