// ViewProgress: following the video's clock and the track's width, placing x, and stepping per frame or per device pixel while it plays.
#include "viewprogress.h"

#include "devicescale.h"
#include "viewvideo.h"

#include <QtQuick/qquickwindow.h>

#include <algorithm>

namespace {

// Faster than one device pixel per 25 ms: every frame; slower: a wake per pixel.
constexpr qint64 kPerFrameNs = 25000000;

} // namespace

ViewProgress::ViewProgress(QQuickItem *parent) : QQuickItem(parent) {}

ViewProgress::~ViewProgress()
{
    stopClock();
}

void ViewProgress::setVideo(ViewVideo *video)
{
    if (m_video == video)
        return;
    disconnect(m_clockMoved);
    m_video = video;
    if (m_video)
        m_clockMoved = connect(m_video, &ViewVideo::clockChanged, this, &ViewProgress::refresh);
    emit videoChanged();
    refresh();
}

void ViewProgress::setTrack(QQuickItem *track)
{
    if (m_track == track)
        return;
    disconnect(m_trackWidth);
    m_track = track;
    if (m_track)
        m_trackWidth = connect(m_track, &QQuickItem::widthChanged, this, &ViewProgress::refresh);
    emit trackChanged();
    refresh();
}

void ViewProgress::itemChange(ItemChange change, const ItemChangeData &data)
{
    QQuickItem::itemChange(change, data);
    if (change == ItemSceneChange || change == ItemVisibleHasChanged) {
        stopClock();
        refresh();
    }
}

void ViewProgress::stopClock()
{
    if (m_clock) {
        m_clock->remove(this);
        m_clock->cancelWake(this);
    }
    m_clock = nullptr;
    m_perFrame = false;
}

// Places x now, then starts or stops the motion.
void ViewProgress::refresh()
{
    if (!m_video || !m_track) {
        stopClock();
        return;
    }
    frame(WindowClock::now());
}

void ViewProgress::frame(qint64 nowNs)
{
    const qint64 duration = m_video && m_track ? m_video->durationUs() : 0;
    if (duration <= 0) {
        stopClock();
        setX(0);
        return;
    }
    const qreal span = m_track->width();
    const qint64 pos = m_video->positionUsAt(nowNs);
    setX(span * std::clamp(double(pos) / double(duration), 0.0, 1.0));
    if (!m_video->advancing() || !isVisible() || !window() || span <= 0) {
        stopClock();
        return;
    }
    // How long one device pixel takes at this speed.
    const double pixels = span * deviceScale(this);
    const qint64 pixelNs = qint64(double(duration) * 1000 / pixels / std::max(0.01, m_video->speed()));
    if (!m_clock)
        m_clock = WindowClock::of(window());
    const bool perFrame = pixelNs < kPerFrameNs;
    if (perFrame && !m_perFrame) {
        m_clock->cancelWake(this);
        m_clock->add(this);
    } else if (!perFrame && m_perFrame) {
        m_clock->remove(this);
    }
    m_perFrame = perFrame;
    if (!perFrame)
        m_clock->wake(this, nowNs + pixelNs);
}
