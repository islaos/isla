// InkCanvas: Annotate's drawing surface, the pointer drawing strokes as scene graph geometry (a node per stroke, in pieces), texts as text nodes, the eraser and Undo.
#pragma once

#include "inklatency.h"
#include "inkstroke.h"

#include <QtGui/qcolor.h>
#include <QtGui/qfont.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

#include <memory>
#include <vector>

class QSGNode;

// The pointer is handled here, in C++: a press starts a stroke with the
// current `tool` ("pen", "marker", "arrow", "box"; "text" asks QML for a
// text field through `textRequested`; "eraser" removes every stroke it
// touches), each move extends it and asks for one frame, and the scene
// graph sync brings only the strokes that changed up to date (InkNodes:
// only their unsettled pieces). Nothing runs per frame and nothing runs
// at all while the pointer rests. The root's children stay in step with
// the strokes, each knowing its stroke's id: Undo and the eraser only
// drop the children whose strokes went. `cursorHidden` blanks the
// pointer, so a screen copy never holds it.
class InkCanvas : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString tool READ tool WRITE setTool NOTIFY toolChanged)
    Q_PROPERTY(QColor color READ color WRITE setColor NOTIFY colorChanged)
    Q_PROPERTY(qreal penWidth MEMBER m_penWidth NOTIFY stylingChanged)
    Q_PROPERTY(qreal markerWidth MEMBER m_markerWidth NOTIFY stylingChanged)
    Q_PROPERTY(qreal markerAlpha MEMBER m_markerAlpha NOTIFY stylingChanged)
    Q_PROPERTY(bool interactive READ interactive WRITE setInteractive NOTIFY interactiveChanged)
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(bool drawing READ drawing NOTIFY drawingChanged)
    Q_PROPERTY(bool measure READ measure WRITE setMeasure NOTIFY measureChanged)
    Q_PROPERTY(bool cursorHidden READ cursorHidden WRITE setCursorHidden NOTIFY cursorHiddenChanged)

public:
    explicit InkCanvas(QQuickItem *parent = nullptr);

    QString tool() const { return m_tool; }
    void setTool(const QString &tool);
    QColor color() const { return m_color; }
    void setColor(const QColor &color);
    bool interactive() const { return m_interactive; }
    void setInteractive(bool interactive);
    int count() const { return int(m_strokes.size()); }
    bool drawing() const { return m_active; }
    bool measure() const { return m_wantMeasure; }
    void setMeasure(bool measure);
    bool cursorHidden() const { return m_cursorHidden; }
    void setCursorHidden(bool hidden);

    // A text's first line with its top left at x, y.
    Q_INVOKABLE void addText(qreal x, qreal y, const QString &text, const QFont &font, const QColor &color);
    Q_INVOKABLE bool undo();
    Q_INVOKABLE void clear();
    // The latency figures since the last call (InkLatency::take).
    Q_INVOKABLE QVariantMap latency();

signals:
    void toolChanged();
    void colorChanged();
    void stylingChanged();
    void interactiveChanged();
    void countChanged();
    void drawingChanged();
    void measureChanged();
    void cursorHiddenChanged();
    void pressed();
    void textRequested(qreal x, qreal y);

protected:
    void mousePressEvent(QMouseEvent *event) override;
    void mouseMoveEvent(QMouseEvent *event) override;
    void mouseReleaseEvent(QMouseEvent *event) override;
    void mouseUngrabEvent() override;
    void itemChange(ItemChange change, const ItemChangeData &value) override;
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;

private:
    void begin(QPointF at);
    void finish();
    void erase(QPointF at);
    void changed(const InkStroke &stroke);
    void removed();
    void applyCursor();

    QString m_tool = QStringLiteral("pen");
    QColor m_color = Qt::white;
    qreal m_penWidth = 5;
    qreal m_markerWidth = 22;
    qreal m_markerAlpha = 0.35;
    bool m_interactive = true;
    std::vector<std::unique_ptr<InkStroke>> m_strokes;
    bool m_active = false;
    bool m_erasing = false;
    // Strokes added or changed since the last sync, by id, and whether any
    // went away.
    std::vector<quint64> m_dirty;
    bool m_removed = false;
    quint64 m_nextId = 1;
    bool m_cursorHidden = false;
    InkLatency m_latency;
    bool m_wantMeasure = false;
};
