// InkSelect: a rectangle chosen over the frozen screen (Capture's area, window and region, Annotate's crop): drag, a click on a window, handles to adjust, the dim around it, all in C++.
#pragma once

#include <QtCore/qrect.h>
#include <QtCore/qvariant.h>
#include <QtGui/qcolor.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

#include <vector>

// `mode`:
// - "pick": a drag draws a new rectangle, a click takes the window under
//   it (`windows`, topmost first); the window under the pointer is lit.
// - "window": only the window under the pointer, lit, a click takes it.
// - "adjust": `rect` with eight handles: a handle resizes it, a drag
//   inside moves it, a drag outside draws a new one; thirds while held.
// - "": nothing is drawn and no pointer is taken.
// Everything outside what is lit is dimmed (all of it while nothing is).
// `bounds` keeps the rectangle inside (empty: the item); `ratio` holds
// its width to height (0: free). `picked` comes once a drag or click
// ends in "pick" or "window", `adjusted` once one ends in "adjust".
// Pointer events move it and ask for one frame; nothing runs per frame
// and nothing at all while the pointer rests.
class InkSelect : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString mode READ mode WRITE setMode NOTIFY modeChanged)
    Q_PROPERTY(QRectF rect READ rect WRITE setRect NOTIFY rectChanged)
    Q_PROPERTY(QRectF bounds READ bounds WRITE setBounds NOTIFY boundsChanged)
    Q_PROPERTY(QVariantList windows READ windows WRITE setWindows NOTIFY windowsChanged)
    Q_PROPERTY(qreal ratio READ ratio WRITE setRatio NOTIFY ratioChanged)
    Q_PROPERTY(bool dragging READ dragging NOTIFY draggingChanged)
    Q_PROPERTY(QColor dim MEMBER m_dim NOTIFY stylingChanged)
    Q_PROPERTY(QColor line MEMBER m_line NOTIFY stylingChanged)
    Q_PROPERTY(QColor accent MEMBER m_accent NOTIFY stylingChanged)

public:
    explicit InkSelect(QQuickItem *parent = nullptr);

    QString mode() const { return m_mode; }
    void setMode(const QString &mode);
    QRectF rect() const { return m_rect; }
    void setRect(const QRectF &rect);
    QRectF bounds() const { return m_bounds; }
    void setBounds(const QRectF &bounds);
    QVariantList windows() const { return m_windowList; }
    void setWindows(const QVariantList &windows);
    qreal ratio() const { return m_ratio; }
    void setRatio(qreal ratio);
    bool dragging() const { return m_drag != Drag::None; }

signals:
    void modeChanged();
    void rectChanged();
    void boundsChanged();
    void windowsChanged();
    void ratioChanged();
    void draggingChanged();
    void stylingChanged();
    void picked(QRectF rect, bool window);
    void adjusted();

protected:
    void mousePressEvent(QMouseEvent *event) override;
    void mouseMoveEvent(QMouseEvent *event) override;
    void mouseReleaseEvent(QMouseEvent *event) override;
    void mouseUngrabEvent() override;
    void hoverMoveEvent(QHoverEvent *event) override;
    void hoverLeaveEvent(QHoverEvent *event) override;
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;

private:
    enum class Drag { None, New, Move, Resize };

    QRectF limits() const;
    QRectF windowAt(QPointF p) const;
    // The handle under p as edges (1 left, 2 right, 4 top, 8 bottom), 0
    // for none.
    int handleAt(QPointF p) const;
    void resizeTo(QPointF p);
    QRectF fitted(QRectF r, int edges) const;
    void setLit(const QRectF &lit);
    void setDrag(Drag drag);
    void pointCursor(QPointF p);

    QString m_mode;
    QRectF m_rect;
    QRectF m_bounds;
    QVariantList m_windowList;
    std::vector<QRectF> m_windows;
    qreal m_ratio = 0;
    QRectF m_lit;
    Drag m_drag = Drag::None;
    QPointF m_anchor;
    QRectF m_start;
    QRectF m_before;
    int m_edges = 0;
    bool m_moved = false;
    QColor m_dim = QColor(10, 14, 24, 107);
    QColor m_line = Qt::white;
    QColor m_accent = QColor(25, 97, 185);
};
