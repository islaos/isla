// The slide and fade of the result pane when the page swaps.
import QtQuick

// 22 px from the side the page came from, 260 ms.
ParallelAnimation {
    id: swap

    required property Item pane

    function run(direction) {
        stop();
        slide.from = direction * 22;
        start();
    }

    NumberAnimation {
        id: slide

        target: swap.pane
        property: "x"
        to: 0
        duration: 260
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        target: swap.pane
        property: "fade"
        from: 0
        to: 1
        duration: 260
        easing.type: Easing.OutCubic
    }
}
