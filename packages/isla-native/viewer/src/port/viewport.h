// ViewPort: zoom and pan of a picture, all in C++: it places its content item, takes the wheel, drags, double clicks and pinches, and glides on a spring stepped by its own window's frames.
#pragma once

#include <QtCore/qpointer.h>
#include <QtCore/qtimer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

#include "portmath.h"
#include "windowclock.h"

// A zoom of 1 is one source pixel per device pixel (the scene's scale
// and the window's pixel ratio counted). At fit the picture sits inside
// the port less `inset`, centred; zoomed, it never leaves a gap at an
// edge it overflows, and stays centred on an axis it does not. Zoom and
// pan glide (a critically damped spring) on this item's window's frames
// only while moving, or jump with `reducedMotion`; a drag and a pinch
// follow the hand at once.
class ViewPort : public QQuickItem, public FrameClient
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QQuickItem *content READ content WRITE setContent NOTIFY contentChanged)
    Q_PROPERTY(int contentWidth READ contentWidth WRITE setContentWidth NOTIFY contentSizeChanged)
    Q_PROPERTY(int contentHeight READ contentHeight WRITE setContentHeight NOTIFY contentSizeChanged)
    Q_PROPERTY(qreal maxZoom READ maxZoom WRITE setMaxZoom NOTIFY maxZoomChanged)
    Q_PROPERTY(qreal inset READ inset WRITE setInset NOTIFY insetChanged)
    Q_PROPERTY(bool reducedMotion READ reducedMotion WRITE setReducedMotion NOTIFY reducedMotionChanged)
    Q_PROPERTY(qreal zoom READ zoom NOTIFY zoomChanged)
    Q_PROPERTY(int zoomPercent READ zoomPercent NOTIFY zoomPercentChanged)
    Q_PROPERTY(qreal fitZoom READ fitZoom NOTIFY fitZoomChanged)
    Q_PROPERTY(bool fitted READ fitted NOTIFY stateChanged)
    Q_PROPERTY(bool zoomed READ zoomed NOTIFY stateChanged)

public:
    explicit ViewPort(QQuickItem *parent = nullptr);
    ~ViewPort() override;

    QQuickItem *content() const { return m_content; }
    void setContent(QQuickItem *content);
    int contentWidth() const { return m_cw; }
    void setContentWidth(int w);
    int contentHeight() const { return m_ch; }
    void setContentHeight(int h);
    qreal maxZoom() const { return m_maxZoom; }
    void setMaxZoom(qreal zoom);
    qreal inset() const { return m_inset; }
    void setInset(qreal inset);
    bool reducedMotion() const { return m_reduced; }
    void setReducedMotion(bool reduced);
    qreal zoom() const { return m_zoom; }
    int zoomPercent() const { return m_percent; }
    qreal fitZoom() const { return m_fit; }
    bool fitted() const;
    bool zoomed() const;

    Q_INVOKABLE void fit();
    Q_INVOKABLE void actual();
    Q_INVOKABLE void zoomIn();
    Q_INVOKABLE void zoomOut();
    // Moves the picture by (dx, dy) item units (+x: more of its left shows).
    Q_INVOKABLE void panBy(qreal dx, qreal dy);
    // Fit at once, no glide (a new source).
    Q_INVOKABLE void reset();

    // For ViewMinimap (C++): the part of the picture in view, 0..1 of
    // its size; and centring the view on a point of it.
    QRectF viewRect() const;
    void centerOn(QPointF normalized, bool glide);

    void frame(qint64 nowNs) override;

signals:
    void contentChanged();
    void contentSizeChanged();
    void maxZoomChanged();
    void insetChanged();
    void reducedMotionChanged();
    void zoomChanged();
    void zoomPercentChanged();
    void fitZoomChanged();
    void stateChanged();
    // The view moved (each step of a glide too).
    void viewChanged();

protected:
    void geometryChange(const QRectF &now, const QRectF &before) override;
    void itemChange(ItemChange change, const ItemChangeData &data) override;
    void wheelEvent(QWheelEvent *event) override;
    void mousePressEvent(QMouseEvent *event) override;
    void mouseMoveEvent(QMouseEvent *event) override;
    void mouseReleaseEvent(QMouseEvent *event) override;
    void mouseDoubleClickEvent(QMouseEvent *event) override;
    void mouseUngrabEvent() override;
    bool event(QEvent *event) override;

private:
    // Where it goes: `jump` lands at once, else it glides.
    void aim(double zoom, PortMath::Center center, bool jump);
    void zoomAtPoint(double zoom, QPointF at, bool jump);
    void refit();
    void place();
    QPointF snapped(QPointF local) const;
    void watchScale();
    bool scaleMoved() const;
    void attach();
    void detach();
    double scale() const;
    double portW() const;
    double portH() const;
    void setZoomValue(double zoom);

    QPointer<QQuickItem> m_content;
    QPointer<WindowClock> m_clock;
    int m_cw = 0, m_ch = 0;
    qreal m_maxZoom = 32, m_inset = 12;
    bool m_reduced = false;
    // Now and where it goes; velocities of the glide.
    double m_zoom = 1, m_tZoom = 1, m_vZoom = 0;
    PortMath::Center m_c, m_tc, m_vc;
    double m_fit = 1;
    // The scale refit() measured with; a reset watches it for a while.
    double m_fitScale = 1;
    QMetaObject::Connection m_scaleWatch;
    QTimer m_scaleWatchEnd;
    int m_percent = 100;
    bool m_moving = false, m_dragging = false;
    qint64 m_prevNs = 0;
    QPointF m_dragFrom;
};
