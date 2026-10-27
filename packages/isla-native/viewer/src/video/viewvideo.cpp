// ViewVideo: its properties, when the player runs (refresh), the resize that restarts it, visibility, the render pass, and the position ViewProgress reads.
#include "viewvideo.h"

#include "devicescale.h"
#include "launch.h"
#include "scope.h"
#include "windowclock.h"

#include <algorithm>
#include <cmath>
#include <unistd.h>

ViewVideo::ViewVideo(QQuickItem *parent) : QQuickItem(parent), m_feed(this), m_link(&m_feed, QStringLiteral("watch"))
{
    setFlag(ItemHasContents, true);
    m_settle.setSingleShot(true);
    m_settle.setInterval(300);
    connect(&m_settle, &QTimer::timeout, this, [this] {
        if (m_link.running() && pixels() != m_link.box()) {
            // The new player starts where this one is; its frame stays.
            setPosition(positionUsAt(WindowClock::now()), m_state);
            m_link.quit(true);
            m_sink.stop();
            // Before Ready the pipe's read end is still here: it goes too.
            closePcm();
        }
        refresh();
    });
    m_scaleWatchEnd.setSingleShot(true);
    m_scaleWatchEnd.setInterval(kScaleWatchMs);
    connect(&m_scaleWatchEnd, &QTimer::timeout, this, [this] { disconnect(m_scaleWatch); });
    m_sampler.setInterval(1000);
    connect(&m_sampler, &QTimer::timeout, this, &ViewVideo::sample);
    connect(&m_feed, &FrameFeed::minorKnown, this, &ViewVideo::refresh);
    connect(&m_feed, &FrameFeed::notGl, this, [this] { fail(QStringLiteral("gpu")); });
    connect(&m_feed, &FrameFeed::delivered, this, [this](qint64 us) {
        m_frameUs = us;
        if (SyncProbe::enabled())
            m_probe.frame(us);
    });
    if (SyncProbe::enabled())
        m_sink.tap = [this](const char *data, qsizetype bytes, qint64 ahead) { m_probe.audio(data, bytes, ahead); };
    connect(&m_feed, &FrameFeed::firstShown, this, [this] {
        m_startMs = int(m_since.elapsed());
        emit startMsChanged();
        setStatus(QStringLiteral("ready"));
    });
    connect(&m_link, &WatchLink::ready, this, &ViewVideo::onReady);
    connect(&m_link, &WatchLink::position, this, &ViewVideo::onPosition);
    connect(&m_link, &WatchLink::failed, this, [this](const QString &e, const QString &l) { fail(e, l); });
    connect(&m_link, &WatchLink::crashed, this, [this] { fail(QStringLiteral("crashed")); });
    connect(&m_sink, &PcmSink::underrunsChanged, this, &ViewVideo::devChanged);
}

ViewVideo::~ViewVideo()
{
    stopAll();
}

void ViewVideo::setSource(const QString &source)
{
    if (m_source == source)
        return;
    stopAll();
    m_source = source;
    m_error.clear();
    m_limit.clear();
    m_videoSize = QSize();
    m_durationUs = 0;
    m_hasAudio = false;
    m_codec.clear();
    m_fps = 0;
    m_decoderUsed.clear();
    m_startMs = 0;
    m_frameUs = 0;
    m_feed.clear();
    m_probe.reset();
    m_since.start();
    setPosition(0, wallproto::StatePaused);
    emit sourceChanged();
    emit factsChanged();
    emit startMsChanged();
    m_status = source.isEmpty() ? QString() : QStringLiteral("loading");
    emit statusChanged();
    refresh();
}

void ViewVideo::setPlaying(bool playing)
{
    if (m_playing == playing)
        return;
    setPosition(positionUsAt(WindowClock::now()), m_state);
    m_playing = playing;
    emit playingChanged();
    if (playing && m_ended) {
        m_link.seek(0);
        setPosition(0, wallproto::StatePlaying);
    }
    m_link.setPlaying(playing);
    m_sink.setPaused(!playing);
    if (playing && m_state == wallproto::StatePlaying)
        m_link.replay();
    emit clockChanged();
}

void ViewVideo::setVolume(qreal volume)
{
    volume = std::clamp<qreal>(volume, 0, 1);
    if (m_volume == volume)
        return;
    m_volume = volume;
    emit volumeChanged();
    applyVolume();
}

void ViewVideo::setMuted(bool muted)
{
    if (m_muted == muted)
        return;
    m_muted = muted;
    emit mutedChanged();
    applyVolume();
}

void ViewVideo::applyVolume()
{
    m_sink.setVolume(m_muted ? 0 : m_volume);
}

void ViewVideo::setLoop(bool loop)
{
    if (m_loop == loop)
        return;
    m_loop = loop;
    emit loopChanged();
    m_link.setLoop(loop);
}

void ViewVideo::setSpeed(qreal speed)
{
    speed = std::clamp<qreal>(speed, 0.25, 2);
    if (m_speed == speed)
        return;
    setPosition(positionUsAt(WindowClock::now()), m_state);
    m_speed = speed;
    emit speedChanged();
    m_link.setSpeed(quint32(std::lround(speed * 1000)));
    emit clockChanged();
}

void ViewVideo::setUiScale(qreal scale)
{
    if (scale < 0 || m_uiScale == scale)
        return;
    m_uiScale = scale;
    emit uiScaleChanged();
    if (m_link.running())
        m_settle.start();
    else
        QTimer::singleShot(0, this, &ViewVideo::refresh);
}

void ViewVideo::seek(int ms)
{
    qint64 us = std::max<qint64>(0, qint64(ms) * 1000);
    if (m_durationUs > 0)
        us = std::min(us, m_durationUs);
    m_link.seek(us);
    const bool wasEnded = m_ended;
    setPosition(us, m_ended ? (m_playing ? wallproto::StatePlaying : wallproto::StatePaused) : m_state);
    if (wasEnded && m_playing)
        m_link.replay();
}

qint64 ViewVideo::positionUsAt(qint64 nowNs) const
{
    if (!advancing())
        return m_posUs;
    const qint64 us = m_posUs + qint64(double(nowNs - m_posAtNs) / 1000.0 * m_speed);
    return m_durationUs > 0 ? std::min(us, m_durationUs) : us;
}

bool ViewVideo::advancing() const
{
    return m_state == wallproto::StatePlaying && m_playing && m_link.running();
}

void ViewVideo::setPosition(qint64 us, quint32 state)
{
    const int was = positionMs();
    m_posUs = us;
    m_posAtNs = WindowClock::now();
    m_state = state;
    if (positionMs() != was)
        emit positionChanged();
    const bool ended = state == wallproto::StateEnded;
    if (m_ended != ended) {
        m_ended = ended;
        emit endedChanged();
    }
    emit clockChanged();
}

QSize ViewVideo::pixels() const
{
    const qreal dpr = window() ? window()->effectiveDevicePixelRatio() : 1;
    const qreal s = m_uiScale > 0 ? m_uiScale * dpr : deviceScale(this);
    const int w = std::min(int(std::lround(width() * s)), int(wallproto::kMaxWidth));
    const int h = std::min(int(std::lround(height() * s)), int(wallproto::kMaxHeight));
    if (w < int(wallproto::kMinSize) || h < int(wallproto::kMinSize))
        return {};
    return QSize(w, h);
}

// The one place that decides whether a player runs.
void ViewVideo::refresh()
{
    if (m_source.isEmpty() || !m_error.isEmpty())
        return;
    if (!isVisible() || !window()) {
        stopAll();
        return;
    }
    if (!available())
        return fail(QStringLiteral("unavailable"));
    if (pixels().isEmpty() || m_feed.minor() == 0) {
        // The render pass learns the render node.
        update();
        return;
    }
    if (!m_link.running() && !m_opening && !m_settle.isActive() && Scope::whenDecided(this, [this] { refresh(); }))
        start();
}

bool ViewVideo::available() const
{
    return Launch::available();
}

void ViewVideo::setStatus(const QString &status)
{
    if (m_status == status)
        return;
    m_status = status;
    emit statusChanged();
}

void ViewVideo::geometryChange(const QRectF &now, const QRectF &before)
{
    QQuickItem::geometryChange(now, before);
    if (now.size() == before.size())
        return;
    if (m_link.running())
        m_settle.start();
    else
        QTimer::singleShot(0, this, &ViewVideo::refresh);
}

void ViewVideo::itemChange(ItemChange change, const ItemChangeData &data)
{
    QQuickItem::itemChange(change, data);
    if (change == ItemSceneChange || change == ItemVisibleHasChanged) {
        refresh();
    } else if (change == ItemDevicePixelRatioHasChanged) {
        if (m_link.running())
            m_settle.start();
        else
            QTimer::singleShot(0, this, &ViewVideo::refresh);
    }
}

QSGNode *ViewVideo::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    return m_feed.paint(old, window(), boundingRect(), 0);
}
