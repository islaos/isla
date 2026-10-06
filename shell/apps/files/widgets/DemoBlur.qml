// Demo mode's veil for Files: a blur that leaves names, paths and previews unreadable.
import QtQuick
import QtQuick.Effects

// The layer effect of anything that shows a name, a path or a file's
// content while demo mode is on and the path is outside ~/Demo:
//
//     layer.enabled: !Demo.reveals(entry.path)
//     layer.effect: DemoBlur {}
//
// Demo.reveals is true whenever demo mode is off, so the layer (and its
// cost) only exists while a recording needs it. The shape and color of
// the text stay, the letters do not.
MultiEffect {
    blurEnabled: true
    blurMax: 32
    blur: 1
    blurMultiplier: 1.5
}
