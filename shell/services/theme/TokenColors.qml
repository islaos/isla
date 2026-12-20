// The theme's colors on screen, one property per token: what Theme's tokens alias, written by the crossfade (TokenCrossfade).
import QtQuick

// Plain properties with no bindings: Isla.Fade's TokenFade writes them
// from C++ while a switch fades, or the crossfade's fallback sets them at
// once. Views read them through Theme, never here.
QtObject {
    property color rest
    property color sheet
    property color raised
    property color raisedHigh
    property color overlay
    property color hover
    property color selected
    property color input
    property color ink
    property color inkDim
    property color inkFaint
    property color inkDisabled
    property color line
    property color border
    property color fill
    property color fillHover
    property color fillPress
    property color accent
    property color inkOnAccent
    property color accentTint
    property color accentTint2
    property color danger
    property color dangerTint
    property color inkOnDanger
    property color success
    property color successFill
    property color inkOnSuccess
    property color successTint
    property color warning
    property color warningTint
    property color attention
    property color attentionTint
    property color tip
    property color tipInk
    property color scrim
    property color shadow
    property color restShadow
    property color knob
    property color bubbleOut
    property color chip
    property color chipEdge
    property color well
    property color mention
}
