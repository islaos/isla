// ViewPort: its properties, the aims (fit, 100%, the steps, a pan), the glide on the window's frames, and the content's placement.
#include "viewport.h"

#include "devicescale.h"

#include <QtQuick/qquickwindow.h>

#include <algorithm>
#include <cmath>

namespace {

// The glide's response: about 0.3 s to settle, no overshoot.
constexpr double kOmega = 2 * M_PI / 0.32;
// A stalled frame must not fling the view.
constexpr double kMaxStep = 1.0 / 30;
// How long after a reset the scale is watched: longer than any reveal.
constexpr int kScaleWatchMs = 1000;

} // namespace

ViewPort::ViewPort(QQuickItem *parent) : QQuickItem(parent)
{
    setAcceptedMouseButtons(Qt::LeftButton);
    m_scaleWatchEnd.setSingleShot(true);
    m_scaleWatchEnd.setInterval(kScaleWatchMs);
    connect(&m_scaleWatchEnd, &QTimer::timeout, this, [this] { disconnect(m_scaleWatch); });
}

ViewPort::~ViewPort()
{
    detach();
}

void ViewPort::setContent(QQuickItem *content)
{
    if (m_content == content)
        return;
    m_content = content;
    emit contentChanged();
    place();
}

void ViewPort::setContentWidth(int w)
{
    if (m_cw == w)
        return;
    m_cw = w;
    emit contentSizeChanged();
    reset();
}

void ViewPort::setContentHeight(int h)
{
    if (m_ch == h)
        return;
    m_ch = h;
    emit contentSizeChanged();
    reset();
}

void ViewPort::setMaxZoom(qreal zoom)
{
    if (m_maxZoom == zoom || zoom <= 0)
        return;
    m_maxZoom = zoom;
    emit maxZoomChanged();
    refit();
}

void ViewPort::setInset(qreal inset)
{
    if (m_inset == inset)
        return;
    m_inset = inset;
    emit insetChanged();
    refit();
}

void ViewPort::setReducedMotion(bool reduced)
{
    if (m_reduced == reduced)
        return;
    m_reduced = reduced;
    emit reducedMotionChanged();
    if (reduced && m_moving)
        aim(m_tZoom, m_tc, true);
}

bool ViewPort::fitted() const
{
    return std::abs(m_tZoom - m_fit) <= m_fit * 1e-4;
}

bool ViewPort::zoomed() const
{
    return m_tZoom > m_fit * (1 + 1e-4);
}

double ViewPort::scale() const
{
    return deviceScale(this);
}

double ViewPort::portW() const
{
    return width() * scale();
}

double ViewPort::portH() const
{
    return height() * scale();
}

void ViewPort::fit()
{
    aim(m_fit, PortMath::Center{m_cw / 2.0, m_ch / 2.0}, false);
}

void ViewPort::actual()
{
    aim(1, m_tc, false);
}

void ViewPort::zoomIn()
{
    aim(PortMath::stepZoom(m_tZoom, true, m_fit, m_maxZoom), m_tc, false);
}

void ViewPort::zoomOut()
{
    aim(PortMath::stepZoom(m_tZoom, false, m_fit, m_maxZoom), m_tc, false);
}

void ViewPort::panBy(qreal dx, qreal dy)
{
    const double k = scale() / m_tZoom;
    aim(m_tZoom, PortMath::Center{m_tc.x - dx * k, m_tc.y - dy * k}, false);
}

void ViewPort::reset()
{
    refit();
    aim(m_fit, PortMath::Center{m_cw / 2.0, m_ch / 2.0}, true);
    watchScale();
}

// An ancestor's scale animation (the body's reveal) moves no geometry of
// this item: for a while after a reset, each of the window's frames
// checks the scale, and nothing runs once the watch ends.
void ViewPort::watchScale()
{
    if (!window())
        return;
    disconnect(m_scaleWatch);
    m_scaleWatch = connect(window(), &QQuickWindow::afterAnimating, this, [this] {
        if (scaleMoved())
            refit();
    });
    m_scaleWatchEnd.start();
}

bool ViewPort::scaleMoved() const
{
    return std::abs(scale() - m_fitScale) > 1e-9 * m_fitScale;
}

QRectF ViewPort::viewRect() const
{
    if (m_cw <= 0 || m_ch <= 0 || m_zoom <= 0)
        return QRectF(0, 0, 1, 1);
    const double hw = portW() / (2 * m_zoom), hh = portH() / (2 * m_zoom);
    const QRectF r((m_c.x - hw) / m_cw, (m_c.y - hh) / m_ch, 2 * hw / m_cw, 2 * hh / m_ch);
    return r.intersected(QRectF(0, 0, 1, 1));
}

void ViewPort::centerOn(QPointF normalized, bool glide)
{
    aim(m_tZoom, PortMath::Center{normalized.x() * m_cw, normalized.y() * m_ch}, !glide);
}

void ViewPort::zoomAtPoint(double zoom, QPointF at, bool jump)
{
    const double z = std::clamp(zoom, std::min(m_fit, double(m_maxZoom)), double(m_maxZoom));
    const double s = scale();
    const auto c = PortMath::zoomAt(m_tc, m_tZoom, z, (at.x() - width() / 2) * s, (at.y() - height() / 2) * s);
    aim(z, c, jump);
}

void ViewPort::aim(double zoom, PortMath::Center center, bool jump)
{
    const bool wasFitted = fitted(), wasZoomed = zoomed();
    m_tZoom = std::clamp(zoom, std::min(m_fit, double(m_maxZoom)), double(m_maxZoom));
    m_tc = PortMath::clamp(center, m_tZoom, m_cw, m_ch, portW(), portH());
    if (jump || m_reduced || !window()) {
        m_c = m_tc;
        m_vZoom = 0;
        m_vc = PortMath::Center{};
        detach();
        setZoomValue(m_tZoom);
        place();
    } else {
        attach();
    }
    // The readout says where the glide goes, at once: no QML binding runs
    // on each of its frames.
    const int percent = int(std::lround(m_tZoom * 100));
    if (percent != m_percent) {
        m_percent = percent;
        emit zoomPercentChanged();
    }
    if (wasFitted != fitted() || wasZoomed != zoomed())
        emit stateChanged();
}

// A new port size or fit: at fit it stays at fit, else it re-clamps.
void ViewPort::refit()
{
    m_fitScale = scale();
    const double fit = PortMath::fitZoom(m_cw, m_ch, portW(), portH(), m_inset * m_fitScale);
    const bool atFit = fitted();
    if (fit != m_fit) {
        m_fit = fit;
        emit fitZoomChanged();
    }
    if (atFit)
        aim(m_fit, PortMath::Center{m_cw / 2.0, m_ch / 2.0}, true);
    else
        aim(m_tZoom, m_tc, true);
}

void ViewPort::frame(qint64 nowNs)
{
    const double dt = std::min(double(nowNs - m_prevNs) / 1e9, kMaxStep);
    m_prevNs = nowNs;
    if (dt <= 0)
        return;
    if (scaleMoved()) {
        refit();
        return;
    }
    // The zoom glides in log space, so 100% to 3200% feels as 50% to 100%.
    double lz = std::log(m_zoom);
    PortMath::springStep(lz, m_vZoom, std::log(m_tZoom), kOmega, dt);
    PortMath::springStep(m_c.x, m_vc.x, m_tc.x, kOmega, dt);
    PortMath::springStep(m_c.y, m_vc.y, m_tc.y, kOmega, dt);
    double z = std::exp(lz);
    const bool settled = std::abs(lz - std::log(m_tZoom)) < 1e-4 && std::abs(m_vZoom) < 1e-3
                         && std::abs(m_c.x - m_tc.x) * z < 0.05 && std::abs(m_c.y - m_tc.y) * z < 0.05
                         && std::hypot(m_vc.x, m_vc.y) * z < 1;
    if (settled) {
        aim(m_tZoom, m_tc, true);
        return;
    }
    m_c = PortMath::clamp(m_c, z, m_cw, m_ch, portW(), portH());
    setZoomValue(z);
    place();
}

void ViewPort::setZoomValue(double zoom)
{
    if (m_zoom != zoom) {
        m_zoom = zoom;
        emit zoomChanged();
    }
}

// The content's geometry in its parent's coordinates. Settled, its
// top-left sits on a whole device pixel: at 100% each pixel of the
// picture covers exactly one of the screen's.
void ViewPort::place()
{
    if (!m_content || m_cw <= 0 || m_ch <= 0)
        return;
    if (scaleMoved()) {
        refit();
        return;
    }
    const double s = m_zoom / m_fitScale;
    QPointF topLeft(width() / 2 - m_c.x * s, height() / 2 - m_c.y * s);
    if (!m_moving)
        topLeft = snapped(topLeft);
    QQuickItem *parent = m_content->parentItem();
    m_content->setPosition(parent && parent != this ? mapToItem(parent, topLeft) : topLeft);
    m_content->setSize(QSizeF(m_cw * s, m_ch * s));
    emit viewChanged();
}

// `local` moved to the nearest whole device pixel of the window.
QPointF ViewPort::snapped(QPointF local) const
{
    const double dpr = window() ? window()->effectiveDevicePixelRatio() : 1;
    const QPointF scene = mapToScene(local);
    return mapFromScene(QPointF(std::round(scene.x() * dpr) / dpr, std::round(scene.y() * dpr) / dpr));
}

void ViewPort::attach()
{
    if (m_moving || !window())
        return;
    m_clock = WindowClock::of(window());
    m_moving = true;
    m_prevNs = WindowClock::now();
    m_clock->add(this);
}

void ViewPort::detach()
{
    if (m_clock)
        m_clock->remove(this);
    m_clock = nullptr;
    m_moving = false;
}

void ViewPort::geometryChange(const QRectF &now, const QRectF &before)
{
    QQuickItem::geometryChange(now, before);
    if (now.size() != before.size())
        refit();
    else
        place();
}

void ViewPort::itemChange(ItemChange change, const ItemChangeData &data)
{
    QQuickItem::itemChange(change, data);
    if (change == ItemSceneChange) {
        detach();
        disconnect(m_scaleWatch);
        refit();
    } else if (change == ItemDevicePixelRatioHasChanged) {
        refit();
    }
}
