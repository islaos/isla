// Wheel handler that steps the default sink's volume in 5% notches.
import QtQuick
import qs.services.system

// Scrolling over the parent steps the default sink's volume, one 5% notch
// per wheel click. Touchpads send small deltas; they add up to notches.
WheelHandler {
    property real pending: 0

    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        // Reversing drops what was left over from the other direction.
        if (pending * event.angleDelta.y < 0)
            pending = 0;
        pending += event.angleDelta.y;
        const steps = pending > 0 ? Math.floor(pending / 120) : Math.ceil(pending / 120);
        if (steps !== 0) {
            pending -= steps * 120;
            SystemStatus.stepVolume(steps);
        }
    }
}
