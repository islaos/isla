// The shell's language: feeds the saved choice to Isla.I18n and lists the choices; English without it.
pragma Singleton

import QtQuick
import Quickshell
import qs.services.state

Singleton {
    id: root

    property var translator: null
    // [value, label] pairs for the settings; empty without the module.
    readonly property var options: translator ? [["system", qsTr("System")]].concat(translator.available.map(code => [code, translator.nameOf(code)])) : []

    // For month and day names: the loaded catalog's, else the system's.
    readonly property var locale: translator?.active && !translator.active.startsWith("en") ? Qt.locale(translator.active) : Qt.locale()

    function start() {
    }

    Component.onCompleted: {
        const native = Qt.createComponent(Qt.resolvedUrl("NativeTranslator.qml"), Component.PreferSynchronous, root);
        if (native.status === Component.Ready)
            translator = native.createObject(root, {
                language: Qt.binding(() => IslaState.language)
            });
    }
}
