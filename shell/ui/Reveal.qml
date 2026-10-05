pragma ComponentBehavior: Bound

// Wrapper that blurs and fades content in and out as the island swaps presentations.
import QtQuick
import QtQuick.Effects

// Wraps a piece of island content so it dissolves in and out the way the
// Dynamic Island swaps presentations: outgoing content blurs and fades fast,
// incoming content waits for the shape to start growing, then sharpens and
// settles from a slight shrink. Siblings pass growing `delay` values to
// stagger.
Item {
    id: reveal

    property bool shown: false
    property int delay: 0
    property int inDuration: 300
    property int outDuration: 130
    // Scale at progress 0; the item settles at 1.
    property real fromScale: 0.94
    property real progress: 0

    opacity: progress
    scale: fromScale + (1 - fromScale) * progress
    visible: progress > 0.001
    enabled: shown

    function play() {
        anim.stop();
        pause.duration = shown ? delay : 0;
        tween.from = progress;
        tween.to = shown ? 1 : 0;
        tween.duration = (shown ? inDuration : outDuration) * Math.abs(tween.to - progress);
        tween.easing.type = shown ? Easing.OutCubic : Easing.InQuad;
        anim.start();
    }

    onShownChanged: play()
    Component.onCompleted: progress = shown ? 1 : 0

    SequentialAnimation {
        id: anim

        PauseAnimation {
            id: pause
        }
        NumberAnimation {
            id: tween

            target: reveal
            property: "progress"
        }
    }

    // Blur only while in motion; at rest the content renders directly.
    layer.enabled: progress > 0.001 && progress < 0.999
    layer.effect: MultiEffect {
        blurEnabled: true
        blurMax: 20
        blur: (1 - reveal.progress) * 0.7
    }
}
