// VideoWallpaper: its properties, when a player should run (refresh), the window's exposure, the render pass and what it reports back.
#include "videowallpaper.h"

#include "eglkit.h"
#include "launch.h"
#include "scope.h"

#include <QtCore/qdebug.h>
#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsgrendererinterface.h>

#include <cmath>

VideoWallpaper::VideoWallpaper(QQuickItem *parent) : QQuickItem(parent)
{
    setFlag(ItemHasContents, true);
    m_backoff.setSingleShot(true);
    connect(&m_backoff, &QTimer::timeout, this, &VideoWallpaper::refresh);
    // A player that shows nothing this long after its start is stuck.
    m_firstFrame.setSingleShot(true);
    m_firstFrame.setInterval(15000);
    connect(&m_firstFrame, &QTimer::timeout, this, [this] { breach("no frame in 15 s"); });
}

VideoWallpaper::~VideoWallpaper()
{
    if (m_window)
        m_window->removeEventFilter(this);
    m_wait.reset();
    m_player.reset();
}

void VideoWallpaper::setSource(const QString &source)
{
    if (m_source == source)
        return;
    stopPlayer(false);
    m_source = source;
    m_epoch++;
    m_identity.clear();
    m_error.clear();
    m_limit.clear();
    m_restarts = 0;
    m_resumeUs = 0;
    m_backoff.stop();
    if (m_hasFrame) {
        m_hasFrame = false;
        emit hasFrameChanged();
    }
    {
        QMutexLocker lock(&m_lock);
        m_handoff.set.reset();
        m_handoff.frame.reset();
        m_handoff.clear = true;
        m_handoff.trimGen = 0;
    }
    update();
    emit sourceChanged();
    emit posterKeyChanged();
    setStatus(source.isEmpty() ? QStringLiteral("idle") : QStringLiteral("loading"));
    refresh();
}

void VideoWallpaper::setPlaying(bool playing)
{
    if (m_playing == playing)
        return;
    m_playing = playing;
    emit playingChanged();
    refresh();
}

void VideoWallpaper::setHold(bool hold)
{
    if (m_hold == hold)
        return;
    m_hold = hold;
    emit holdChanged();
    refresh();
}

void VideoWallpaper::setDecoder(const QString &decoder)
{
    if (m_decoder == decoder)
        return;
    m_decoder = decoder;
    emit decoderChanged();
    // A running player picked its decoder at its start.
    stopPlayer(true);
    refresh();
}

void VideoWallpaper::setCap30(bool cap)
{
    if (m_cap30 == cap)
        return;
    m_cap30 = cap;
    emit cap30Changed();
    stopPlayer(true);
    refresh();
}

QString VideoWallpaper::posterKey() const
{
    const QSize px = pixels();
    if (m_identity.isEmpty() || px.isEmpty())
        return {};
    return QStringLiteral("video:%1:%2:%3x%4").arg(m_source, m_identity).arg(px.width()).arg(px.height());
}

QSize VideoWallpaper::pixels() const
{
    const qreal dpr = window() ? window()->effectiveDevicePixelRatio() : 1;
    const int w = int(std::lround(width() * dpr)), h = int(std::lround(height() * dpr));
    if (w < int(wallproto::kMinSize) || h < int(wallproto::kMinSize))
        return {};
    return QSize(std::min(w, int(wallproto::kMaxWidth)), std::min(h, int(wallproto::kMaxHeight)));
}

// The one place that decides whether a player runs, and tells it to play.
void VideoWallpaper::refresh()
{
    if (m_source.isEmpty() || !m_error.isEmpty())
        return;
    if (!Launch::available()) {
        fail(QStringLiteral("unavailable"));
        return;
    }
    const QSize px = pixels();
    if (!window() || px.isEmpty() || m_minor == 0) {
        // The render pass learns the render node.
        update();
        return;
    }
    if (m_player && m_playerSize != px)
        stopPlayer(true);
    // Alive: the player runs (held on its preroll while `hold`).
    const bool alive = m_playing && m_exposed;
    const bool wanted = !m_hasFrame || alive || m_playerSize != px;
    if (m_player) {
        if (m_prerolled && !wanted) {
            stopPlayer(true);
            setStatus(QStringLiteral("paused"));
        } else if (m_prerolled && m_hasFrame && alive && !m_hold && !m_sentPlay) {
            m_sentPlay = m_player->send(wallproto::make(wallproto::Play));
            setStatus(QStringLiteral("playing"));
        }
        return;
    }
    // The first spawn waits for the scope's probe (off the GUI thread).
    if (wanted && !m_backoff.isActive() && Scope::whenDecided(this, [this] { refresh(); }))
        start();
    else if (!wanted)
        setStatus(m_hasFrame ? QStringLiteral("paused") : QStringLiteral("idle"));
}

void VideoWallpaper::setStatus(const QString &status)
{
    if (m_status == status)
        return;
    m_status = status;
    emit statusChanged();
}

void VideoWallpaper::geometryChange(const QRectF &now, const QRectF &before)
{
    QQuickItem::geometryChange(now, before);
    if (now.size() != before.size()) {
        emit posterKeyChanged();
        QTimer::singleShot(0, this, &VideoWallpaper::refresh);
    }
}

void VideoWallpaper::itemChange(ItemChange change, const ItemChangeData &data)
{
    QQuickItem::itemChange(change, data);
    if (change != ItemSceneChange)
        return;
    if (m_window)
        m_window->removeEventFilter(this);
    m_window = data.window;
    m_exposed = m_window && m_window->isExposed();
    if (m_window)
        m_window->installEventFilter(this);
    refresh();
}

// QGuiApplication sets the exposed flag before sending the event. An
// unexposed window (a monitor off, a game scanned out) renders nothing,
// so its frames would only fill the pool: the player stops.
bool VideoWallpaper::eventFilter(QObject *watched, QEvent *event)
{
    if (watched == m_window && event->type() == QEvent::Expose && m_exposed != m_window->isExposed()) {
        m_exposed = m_window->isExposed();
        refresh();
    }
    return QQuickItem::eventFilter(watched, event);
}

QSGNode *VideoWallpaper::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    QQuickWindow *win = window();
    RenderReport report;
    report.epoch = m_epoch;
    if (!win || win->rendererInterface()->graphicsApi() != QSGRendererInterface::OpenGL) {
        report.notGl = win != nullptr;
    } else {
        QMutexLocker lock(&m_lock);
        if (m_handoff.clear) {
            m_handoff.clear = false;
            delete old;
            old = nullptr;
        }
        if (m_minor == 0)
            report.minor = EglKit::renderMinor();
        auto *node = old ? static_cast<VideoNode *>(old) : new VideoNode(win);
        node->apply(m_handoff, win, boundingRect(), &report);
        old = node;
    }
    report.shown = report.shown && !m_hasFrame;
    if (report.minor || report.failedGen || report.notGl || report.shown)
        QMetaObject::invokeMethod(this, [this, report] { onReport(report); }, Qt::QueuedConnection);
    return old;
}

void VideoWallpaper::onReport(const RenderReport &r)
{
    if (r.notGl) {
        qWarning("isla: video wallpapers need Qt Quick on OpenGL");
        fail(QStringLiteral("gpu-unavailable"));
        return;
    }
    if (r.minor && !m_minor) {
        m_minor = r.minor;
        refresh();
    }
    if (r.shown && r.epoch == m_epoch && !m_hasFrame && !m_source.isEmpty()) {
        // firstFrame first: its handler may `hold` before anything plays.
        m_hasFrame = true;
        emit firstFrame();
        emit hasFrameChanged();
        refresh();
    }
    if (r.failedGen && r.failedGen == m_lastBuffers && m_player) {
        // A memfd set failing too leaves nothing to show.
        qInfo("isla: a video wallpaper's buffers did not import (%s)",
              m_fellBack ? "memfd" : "dmabuf, asking for a memfd");
        if (m_fellBack) {
            fail(QStringLiteral("gpu-unavailable"));
            return;
        }
        // The dmabufs are the player's again: nothing of them is released,
        // and frames of them still on their way are dropped (PlayIntake).
        m_fellBack = m_player->send(wallproto::make(wallproto::Fallback));
        m_intake->fallbackSent();
        m_wait.reset();
        m_dmabufs = FdList();
        m_lastBuffers = 0;
        m_firstFrame.start();
        QMutexLocker lock(&m_lock);
        m_handoff.frame.reset();
    }
}
