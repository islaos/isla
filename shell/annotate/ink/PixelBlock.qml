// One pixelated area: the backdrop under it drawn again from a texture 16 times smaller, unsmoothed, so it shows as 16 px blocks that cannot be read back (never a blur).
import QtQuick

// GPU only: the area renders into its small texture once, and again
// only when it moves (the area being dragged) or the backdrop changes.
ShaderEffectSource {
    id: block

    required property Item backdrop
    property rect area: Qt.rect(0, 0, 0, 0)

    x: area.x
    y: area.y
    width: area.width
    height: area.height
    visible: area.width > 0 && area.height > 0
    sourceItem: backdrop
    sourceRect: Qt.rect(area.x - backdrop.x, area.y - backdrop.y, area.width, area.height)
    textureSize: Qt.size(Math.max(1, Math.ceil(area.width / 16)), Math.max(1, Math.ceil(area.height / 16)))
    smooth: false
    hideSource: false
}
