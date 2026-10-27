// InkCanvas: pointer events into strokes, and the strokes into scene graph nodes, brought up to date only as input changes them.
#include "inkcanvas.h"

#include "inknodes.h"

#include <QtGui/qevent.h>
#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsgnode.h>

#include <algorithm>

namespace {
// How far from a stroke's edge the eraser still takes it.
constexpr float eraserReach = 6;

InkKind kindOf(const QString &tool)
{
    if (tool == QLatin1String("marker"))
        return InkKind::Marker;
    if (tool == QLatin1String("arrow"))
        return InkKind::Arrow;
    if (tool == QLatin1String("box"))
        return InkKind::Box;
    if (tool == QLatin1String("pixelate"))
        return InkKind::Pixel;
    return InkKind::Pen;
}

bool isPixel(const std::unique_ptr<InkStroke> &s)
{
    return s->kind() == InkKind::Pixel;
}
} // namespace

InkCanvas::InkCanvas(QQuickItem *parent) : QQuickItem(parent)
{
    setFlag(ItemHasContents, true);
    setAcceptedMouseButtons(Qt::LeftButton);
    connect(this, &InkCanvas::countChanged, this, &InkCanvas::lastIdChanged);
    applyCursor();
}

// The window gets the same cursor as the canvas, which fills it: Qt
// applies a window's own cursor on wl_pointer.enter whatever the position.
// Hyprland 0.56 sends a layer's first enter (as it maps, with no motion)
// at a position off by its monitor's offset on any monitor not at the
// origin (desktop/view/LayerSurface.cpp, onMap, subtracts the monitor's
// position from an already global geometry), so Qt Quick finds no item
// under it and the canvas's own cursor (blank during a screen copy) would
// wait for the first motion.
void InkCanvas::applyCursor()
{
    const Qt::CursorShape shape = m_cursorHidden                    ? Qt::BlankCursor
                                  : m_cursorShown                   ? Qt::ArrowCursor
                                  : m_tool == QLatin1String("text") ? Qt::IBeamCursor
                                                                    : Qt::CrossCursor;
    setCursor(shape);
    if (QQuickWindow *w = window())
        w->setCursor(shape);
}

void InkCanvas::setCursorShown(bool shown)
{
    if (shown == m_cursorShown)
        return;
    m_cursorShown = shown;
    applyCursor();
    emit cursorShownChanged();
}

QVariantList InkCanvas::pixels() const
{
    QVariantList out;
    for (const std::unique_ptr<InkStroke> &s : m_strokes)
        if (isPixel(s) && s->finished())
            out.append(s->area());
    return out;
}

QRectF InkCanvas::pixelDraft() const
{
    return m_active && isPixel(m_strokes.back()) ? m_strokes.back()->area() : QRectF();
}

void InkCanvas::setTool(const QString &tool)
{
    if (tool == m_tool)
        return;
    m_tool = tool;
    applyCursor();
    emit toolChanged();
}

void InkCanvas::setCursorHidden(bool hidden)
{
    if (hidden == m_cursorHidden)
        return;
    m_cursorHidden = hidden;
    applyCursor();
    emit cursorHiddenChanged();
}

void InkCanvas::setColor(const QColor &color)
{
    if (color == m_color)
        return;
    m_color = color;
    emit colorChanged();
}

void InkCanvas::setInteractive(bool interactive)
{
    if (interactive == m_interactive)
        return;
    m_interactive = interactive;
    setAcceptedMouseButtons(interactive ? Qt::LeftButton : Qt::NoButton);
    if (!interactive) {
        finish();
        m_erasing = false;
    }
    emit interactiveChanged();
}

void InkCanvas::setMeasure(bool measure)
{
    if (measure == m_wantMeasure)
        return;
    m_wantMeasure = measure;
    if (measure)
        m_latency.start(window(), this);
    else
        m_latency.stop();
    emit measureChanged();
}

void InkCanvas::itemChange(ItemChange change, const ItemChangeData &value)
{
    if (change == ItemSceneChange && m_wantMeasure)
        m_latency.start(value.window, this);
    QQuickItem::itemChange(change, value);
    if (change == ItemSceneChange)
        applyCursor();
}

void InkCanvas::mousePressEvent(QMouseEvent *event)
{
    if (!m_interactive || event->button() != Qt::LeftButton) {
        event->ignore();
        return;
    }
    emit pressed();
    const QPointF at = event->position();
    if (m_tool == QLatin1String("text")) {
        emit textRequested(at.x(), at.y());
        return;
    }
    if (m_tool == QLatin1String("eraser")) {
        m_erasing = true;
        erase(at);
        return;
    }
    begin(at);
    m_latency.input(event->timestamp());
}

void InkCanvas::mouseMoveEvent(QMouseEvent *event)
{
    if (m_erasing) {
        erase(event->position());
        return;
    }
    if (!m_active || !m_strokes.back()->append(event->position()))
        return;
    m_latency.input(event->timestamp());
    changed(*m_strokes.back());
    if (isPixel(m_strokes.back()))
        emit pixelDraftChanged();
}

void InkCanvas::mouseReleaseEvent(QMouseEvent *)
{
    m_erasing = false;
    finish();
}

void InkCanvas::mouseUngrabEvent()
{
    m_erasing = false;
    finish();
}

void InkCanvas::begin(QPointF at)
{
    const InkKind kind = kindOf(m_tool);
    const bool marker = kind == InkKind::Marker;
    QColor color = m_color;
    if (marker)
        color.setAlphaF(float(m_markerAlpha));
    m_strokes.push_back(std::make_unique<InkStroke>(kind, color, float(marker ? m_markerWidth : m_penWidth), at));
    m_strokes.back()->setId(m_nextId++);
    m_active = true;
    changed(*m_strokes.back());
    emit drawingChanged();
    emit countChanged();
}

// The whole path settles; an arrow, box or pixelated area let go where it
// began leaves nothing behind.
void InkCanvas::finish()
{
    if (!m_active)
        return;
    m_active = false;
    const bool pixel = isPixel(m_strokes.back());
    m_strokes.back()->finish();
    if (m_strokes.back()->empty()) {
        m_strokes.pop_back();
        removed(false);
        emit countChanged();
    } else {
        changed(*m_strokes.back());
        if (pixel)
            emit pixelsChanged();
    }
    if (pixel)
        emit pixelDraftChanged();
    emit drawingChanged();
}

void InkCanvas::erase(QPointF at)
{
    const auto gone = std::stable_partition(m_strokes.begin(), m_strokes.end(),
                                            [at](const std::unique_ptr<InkStroke> &s) { return !s->hits(at, eraserReach); });
    if (gone == m_strokes.end())
        return;
    const bool pixel = std::any_of(gone, m_strokes.end(), isPixel);
    m_strokes.erase(gone, m_strokes.end());
    removed(pixel);
    emit countChanged();
}

void InkCanvas::addText(qreal x, qreal y, const QString &text, const QFont &font, const QColor &color)
{
    if (text.trimmed().isEmpty())
        return;
    m_strokes.push_back(std::make_unique<InkStroke>(text, font, color, QPointF(x, y)));
    m_strokes.back()->setId(m_nextId++);
    changed(*m_strokes.back());
    emit countChanged();
}

bool InkCanvas::undo()
{
    if (m_active || m_strokes.empty())
        return false;
    const bool pixel = isPixel(m_strokes.back());
    m_strokes.pop_back();
    removed(pixel);
    emit countChanged();
    return true;
}

void InkCanvas::clear()
{
    const bool wasActive = m_active;
    const bool pixel = std::any_of(m_strokes.begin(), m_strokes.end(), isPixel);
    m_active = false;
    m_erasing = false;
    m_strokes.clear();
    removed(pixel);
    emit countChanged();
    if (wasActive)
        emit drawingChanged();
}

QVariantMap InkCanvas::latency()
{
    return m_latency.take();
}

// Kept by id, not index: a stroke that ends and another that starts in
// one frame both reach the next sync.
void InkCanvas::changed(const InkStroke &stroke)
{
    if (m_dirty.empty() || m_dirty.back() != stroke.id())
        m_dirty.push_back(stroke.id());
    update();
}

void InkCanvas::removed(bool pixel)
{
    m_removed = true;
    update();
    if (pixel)
        emit pixelsChanged();
}

// Strokes only go (anywhere) or come (at the end), so the children are
// matched in order: one whose id is not the next stroke's has gone. Then
// a node for each new stroke, and the changed strokes brought up to date,
// looked up from the end, where they nearly always are.
QSGNode *InkCanvas::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    QSGNode *root = old ? old : new QSGNode;
    if (m_removed) {
        size_t i = 0;
        for (QSGNode *child = root->firstChild(); child;) {
            QSGNode *next = child->nextSibling();
            if (i < m_strokes.size() && m_strokes[i]->id() == static_cast<InkStrokeNode *>(child)->id) {
                ++i;
            } else {
                root->removeChildNode(child);
                delete child;
            }
            child = next;
        }
        m_removed = false;
    }
    for (size_t i = size_t(root->childCount()); i < m_strokes.size(); ++i)
        root->appendChildNode(new InkStrokeNode(m_strokes[i]->id()));
    for (const quint64 id : m_dirty) {
        QSGNode *child = root->lastChild();
        for (size_t i = m_strokes.size(); i-- > 0 && child; child = child->previousSibling()) {
            if (m_strokes[i]->id() == id) {
                InkNodes::update(static_cast<InkStrokeNode *>(child), *m_strokes[i], window());
                break;
            }
        }
    }
    m_dirty.clear();
    m_latency.synced();
    return root;
}
