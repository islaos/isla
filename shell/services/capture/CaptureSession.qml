// CaptureSession: how a Capture session starts, runs its delay and ends (open, direct shots, the window list, reset); Capture adds what the bar's buttons ask.
import QtQuick
import Quickshell
import qs.services.annotate
import qs.services.core
import "capture-windows.js" as Windows

CaptureState {
    id: root

    // `what` "screenshot", "record" or "text"; false when a screen tool
    // runs or the session is locked.
    function open(screenName, what) {
        if (Annotate.active)
            return false;
        reset();
        mode = what === "record" ? "record" : "screenshot";
        target = what === "record" ? "region" : what === "text" ? "text" : "area";
        if (!Annotate.open(screenName, "", "capture"))
            return false;
        list(screenName);
        return true;
    }

    // Shift+Print ("monitor") and Alt+Print ("window", the active one):
    // the copy, then the shot, with no bar.
    function shoot(screenName, what) {
        if (Annotate.active)
            return false;
        reset();
        mode = "screenshot";
        direct = what === "window" ? "window" : "monitor";
        if (!Annotate.open(screenName, "", "shot")) {
            direct = "";
            return false;
        }
        list(screenName);
        return true;
    }

    // The action now, or after the delay with the screen live again.
    function go(action) {
        menu = "";
        if (delay === 0) {
            action();
            return;
        }
        pending = action;
        left = delay;
        phase = "countdown";
        Annotate.frozen = false;
        timers.startCountdown();
    }

    function list(screenName) {
        cmd.run("printf '{\"monitors\":%s,\"clients\":%s,\"active\":%s}' \"$(hyprctl -j monitors)\" \"$(hyprctl -j clients)\" \"$(hyprctl -j activewindow)\"", [], (code, out) => { // i18n: not text
            const found = Windows.parse(out, screenName);
            if (found) {
                windows = found.windows;
                activeWindow = found.active;
            }
            listed = true;
            shootDirect();
        });
    }

    // A direct shot once both its copy and the windows are in.
    function shootDirect() {
        if (direct === "" || !listed || Annotate.stage !== "shot" || !Annotate.idle)
            return;
        const what = direct;
        direct = "";
        if (what === "window" && activeWindow.width <= 0)
            Annotate.cancel();
        else
            Annotate.output("shot", what === "window" ? activeWindow : Qt.rect(0, 0, 0, 0));
    }

    function reset() {
        timers.stopAll();
        phase = "";
        menu = "";
        pending = null;
        direct = "";
        listed = false;
        windows = [];
        activeWindow = Qt.rect(0, 0, 0, 0);
        region = Qt.rect(0, 0, 0, 0);
    }

    // The picker freezes the screen itself: it starts once this layer has
    // left it.
    function pickColor() {
        Annotate.cancel();
        timers.startPick();
    }

    CommandQueue {
        id: cmd
    }

    CaptureTimers {
        id: timers

        session: root
    }

    CaptureKeys {
        session: root
    }
}
