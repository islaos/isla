// The band between its origin and the pointer, in content coordinates, kept inside the content.
.pragma library

function area(view, origin, pointer) {
    const top = view.originY;
    const bottom = top + Math.max(view.contentHeight, view.height);
    const clampX = (v) => Math.max(0, Math.min(view.width, v));
    const clampY = (v) => Math.max(top, Math.min(bottom, v));
    const x1 = clampX(origin.x),
        x2 = clampX(pointer.x + view.contentX);
    const y1 = clampY(origin.y),
        y2 = clampY(pointer.y + view.contentY);
    return {
        x: Math.min(x1, x2),
        y: Math.min(y1, y2),
        width: Math.abs(x2 - x1),
        height: Math.abs(y2 - y1),
    };
}
