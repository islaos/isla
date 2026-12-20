// Quick Look's keyboard: close, walk, scroll, open, pause and copy.
import QtQuick
import qs.apps.files

QtObject {
    // The Quick Look overlay, its body loader and controller.
    required property var host
    required property var body
    required property var controller

    // True when the key was consumed.
    function handleKey(event) {
        return navigationKey(event.key) || actionKey(event);
    }

    // Close, walk and scroll.
    function navigationKey(key) {
        if (key === Qt.Key_Escape || key === Qt.Key_Space) {
            host.hide();
            return true;
        }
        const step = key === Qt.Key_Left || key === Qt.Key_Up ? -1 : (key === Qt.Key_Right || key === Qt.Key_Down ? 1 : 0);
        if (step !== 0) {
            host.go(host.index + step);
            return true;
        }
        if (key !== Qt.Key_PageDown && key !== Qt.Key_PageUp)
            return false;
        scroll(key === Qt.Key_PageDown ? 1 : -1);
        return true;
    }

    // Open, pause and copy.
    function actionKey(event) {
        switch (event.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            controller.openDefault();
            return true;
        case Qt.Key_K:
            if (body.shown && body.shown.toggle)
                body.shown.toggle();
            return true;
        case Qt.Key_C:
            return copySelection(event);
        }
        return false;
    }

    // Ctrl+C with text selected in the body.
    function copySelection(event) {
        if (!(event.modifiers & Qt.ControlModifier) || !body.shown || !body.shown.selectedText)
            return false;
        Files.request("copyText", {
            "text": body.shown.selectedText
        });
        return true;
    }

    function scroll(direction) {
        if (body.shown && body.shown.scroll)
            body.shown.scroll(direction);
    }
}
