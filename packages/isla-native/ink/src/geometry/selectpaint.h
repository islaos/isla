// SelectPaint: InkSelect's scene graph, a fixed set of rectangle nodes (the dim around, the outline, the thirds, the handles) moved to the selection.
#pragma once

#include <QtCore/qrect.h>
#include <QtGui/qcolor.h>

class QQuickWindow;
class QSGNode;

// What is drawn: `lit` clear and the rest of `size` dimmed (all of it
// when `lit` is empty), a 2 px outline outside `lit` with a 1 px dark
// edge (`accent` for a window, else `line`), the eight handles and the
// thirds when asked. `shown` false draws nothing.
struct SelectLook
{
    bool shown = false;
    QSizeF size;
    QRectF lit;
    bool window = false;
    bool handles = false;
    bool thirds = false;
    QColor dim;
    QColor line;
    QColor accent;
};

namespace SelectPaint {
// Brings `root` (made on the first call, nullptr) up to `look`.
QSGNode *update(QSGNode *root, QQuickWindow *window, const SelectLook &look);
} // namespace SelectPaint
