// The theme's crossfade: Isla.Fade's TokenFade (fade/NativeFade.qml) when it loads, else every token swapped at once.
import QtQml

// Nothing imports Isla.Fade by name but fade/NativeFade.qml, compiled here
// by URL once: a shell whose QML_IMPORT_PATH lacks isla-native still
// loads, logs one warning, and switches themes without the fade. With it,
// the colors move in C++ (no script per frame); without it, `tokens`
// changes are copied onto `target` in one pass per switch.
QtObject {
    id: crossfade

    required property QtObject target
    property var tokens: ({})
    property int duration: 360

    readonly property Component type: Qt.createComponent(Qt.resolvedUrl("fade/NativeFade.qml"), Component.PreferSynchronous, crossfade)
    property QtObject fade: null

    // Every token of the map the target has, at once.
    function swap() {
        for (const name of Object.keys(tokens))
            if (name in target)
                target[name] = tokens[name];
    }

    onTokensChanged: {
        if (!fade)
            swap();
    }

    Component.onCompleted: {
        if (type && type.status === Component.Ready)
            fade = type.createObject(crossfade, {
                target: crossfade.target,
                duration: Qt.binding(() => crossfade.duration),
                tokens: Qt.binding(() => crossfade.tokens)
            });
        if (!fade) {
            console.warn("isla: theme switches without the crossfade (Isla.Fade did not load): " + (type ? type.errorString().trim() : "no component")); // i18n: not text
            swap();
        }
    }
}
