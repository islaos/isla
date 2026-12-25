// ViewImage's players: the source opened off the GUI thread, the View player's Open with the checked picture, its Ready, one write-sealed memfd and one Frame through ViewIntake, its end; and the muted looping Watch of an animated picture.
#include "viewimage.h"

#include "fileopen.h"
#include "viewerrors.h"

#include <QtCore/qdebug.h>

#include <algorithm>
#include <ctime>

namespace {

qint64 nowNs()
{
    timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return qint64(t.tv_sec) * 1000000000 + t.tv_nsec;
}

// The View box: any upright picture up to kMaxImageSide a side fits it;
// the player keeps the buffer within kMaxViewPixels.
const QSize kViewBox(int(wallproto::kMaxImageSide), int(wallproto::kMaxImageSide));

} // namespace

// The source opened on a worker (a stalled mount holds no GUI thread),
// then `then` with it, unless a source change or a stop came first.
void ViewImage::openSource(void (ViewImage::*then)(const VideoFile &))
{
    const quint64 generation = ++m_openGeneration;
    m_opening = true;
    FileOpen::start(this, m_source, ViewErrors::pictures(), [this, generation, then](VideoFile &file) {
        if (generation != m_openGeneration)
            return;
        m_opening = false;
        (this->*then)(file);
    });
}

void ViewImage::cancelOpen()
{
    ++m_openGeneration;
    m_opening = false;
}

void ViewImage::startView()
{
    // The open counts too: a stalled mount times out like a stalled player.
    m_viewTimeout.start();
    openSource(&ViewImage::onViewFile);
}

void ViewImage::onViewFile(const VideoFile &file)
{
    if (!file.error().isEmpty())
        return fail(file.error(),
                    file.error() == QLatin1String("too-large") ? ViewErrors::fileLimit(file.size()) : QString());
    m_view = PlayerProcess::start(
        0, QStringLiteral("view"), [this](const wallproto::Packet &p, FdList &fds) { onViewPacket(p, fds); },
        [this](bool malformed) {
            if (malformed)
                qWarning().noquote() << "isla: Isla Viewer's player misbehaved on" << m_source;
            onViewEnd();
        });
    if (!m_view)
        return fail(QStringLiteral("unavailable"));
    wallproto::Packet open = wallproto::make(wallproto::Open);
    open.mode = wallproto::ModeView;
    open.decoder = wallproto::DecoderCpu;
    open.width = quint32(kViewBox.width());
    open.height = quint32(kViewBox.height());
    const int fd = file.fd();
    m_view->send(open, &fd, 1);
    m_intake.emplace(open.width, open.height);
}

void ViewImage::onViewPacket(const wallproto::Packet &p, FdList &fds)
{
    auto verdict = wallproto::Verdict::Malformed;
    switch (p.kind) {
    case wallproto::Ready:
        verdict = m_intake->ready(p);
        if (verdict == wallproto::Verdict::Accept)
            onViewReady(p);
        break;
    case wallproto::Buffers:
        return onViewBuffers(p, fds);
    case wallproto::Frame:
        verdict = m_intake->frame(p, fds.count() > 0, nowNs());
        if (verdict == wallproto::Verdict::Accept) {
            m_viewDone = true;
            m_viewTimeout.stop();
            m_feed.addFrame(0, 0, -1);
        }
        break;
    case wallproto::Error:
        return fail(ViewErrors::name(p.code, true), ViewErrors::limit(p, true));
    default:
        break;
    }
    if (verdict != wallproto::Verdict::Accept) {
        qWarning().noquote() << "isla: Isla Viewer's player broke the protocol on" << m_source;
        m_view->kill();
        fail(QStringLiteral("crashed"));
    }
}

void ViewImage::onViewReady(const wallproto::Packet &p)
{
    m_imageSize = QSize(int(p.width), int(p.height));
    m_animated = (p.flags & wallproto::kReadyAnimated) != 0;
    m_codec = ViewErrors::codecName(p.code, true);
    emit factsChanged();
}

void ViewImage::onViewBuffers(const wallproto::Packet &p, FdList &fds)
{
    bool ok = false;
    Layout layout = Layout::from(p, fds, kViewBox, &ok, Layout::Fit::Within);
    // Drawn before it was sent: sealed against writes too.
    ok = ok && !layout.dmabuf && wallproto::isFrozenMemfd(fds.at(0), layout.bytes());
    if (!ok || m_intake->buffers(p) != wallproto::Verdict::Accept) {
        qWarning().noquote() << "isla: Isla Viewer's player sent bad buffers for" << m_source;
        m_view->kill();
        return fail(QStringLiteral("crashed"));
    }
    layout.mipmaps = true;
    m_feed.addSet(layout, fds, m_view->channel());
}

// The View player exits after its frame; before it, that is a crash.
void ViewImage::onViewEnd()
{
    m_view.reset();
    m_intake.reset();
    if (!m_viewDone)
        fail(QStringLiteral("crashed"));
}

// The animation, on the processor's first frame: its box is the source
// within Watch's limits, the item draws it scaled like the still.
void ViewImage::startWatch()
{
    openSource(&ViewImage::onWatchFile);
}

void ViewImage::onWatchFile(const VideoFile &file)
{
    if (!file.error().isEmpty()) {
        m_watchGaveUp = true;
        return;
    }
    WatchLink::Options o;
    o.box = QSize(std::clamp(m_imageSize.width(), int(wallproto::kMinSize), int(wallproto::kMaxWidth)),
                  std::clamp(m_imageSize.height(), int(wallproto::kMinSize), int(wallproto::kMaxHeight)));
    o.minor = m_feed.minor();
    o.startUs = m_frameUs;
    o.picture = true;
    m_watch.setLoop(true);
    m_watch.setPlaying(true);
    if (!m_watch.start(file, o, -1))
        m_watchGaveUp = true;
}
