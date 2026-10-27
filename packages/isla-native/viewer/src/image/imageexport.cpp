// ImageExport: the source's open, the Export player's Open, its Ready, Buffers and Frame through ExportIntake, the PNG encode on the pool, the timeout and the one answer.
#include "imageexport.h"

#include "fileopen.h"
#include "pngexport.h"
#include "viewerrors.h"

#include <QtCore/qdebug.h>
#include <QtCore/qpointer.h>

#include <unistd.h>

namespace {

// A 64 MP picture decodes, turns and seals in a few seconds on the
// processor; a stalled mount or a hung player is given up.
constexpr int kTimeoutMs = 30000;

// Any upright picture within the caps fits it; ExportIntake holds the
// buffer to Ready's own size.
const QSize kExportBox(int(wallproto::kMaxImageSide), int(wallproto::kMaxImageSide));

// The player's Error as an export's error.
QString errorOf(quint32 code)
{
    switch (code) {
    case wallproto::ErrorTooLarge:
        return QStringLiteral("too-large");
    case wallproto::ErrorNotVideo:
    case wallproto::ErrorUnsupported:
    case wallproto::ErrorDecodeFailed:
        return QStringLiteral("damaged");
    case wallproto::ErrorKernel:
        return QStringLiteral("unavailable");
    default:
        return QStringLiteral("crashed");
    }
}

} // namespace

ImageExport::ImageExport(const QString &source, const QString &path, QObject *parent) : QObject(parent), m_path(path)
{
    m_timeout.setSingleShot(true);
    m_timeout.setInterval(kTimeoutMs);
    // finish() stops the player: Reaper kills it after its grace.
    connect(&m_timeout, &QTimer::timeout, this, [this] { finish(QStringLiteral("timeout")); });
    m_timeout.start();
    FileOpen::start(this, source, ViewErrors::pictures(), [this](VideoFile &file) { onFile(file); });
}

ImageExport::~ImageExport()
{
    if (m_pixels >= 0)
        close(m_pixels);
}

void ImageExport::onFile(const VideoFile &file)
{
    if (m_finished)
        return;
    if (!file.error().isEmpty()) {
        const bool damaged = file.error() == QLatin1String("not-image");
        return finish(file.error() == QLatin1String("too-large") ? file.error()
                      : damaged                                  ? QStringLiteral("damaged")
                                                                 : QStringLiteral("unavailable"));
    }
    m_player = PlayerProcess::start(
        0, QStringLiteral("export"), [this](const wallproto::Packet &p, FdList &fds) { onPacket(p, fds); },
        [this](bool) {
            m_player.reset();
            if (!m_encoding)
                finish(QStringLiteral("crashed"));
        });
    if (!m_player)
        return finish(QStringLiteral("unavailable"));
    wallproto::Packet open = wallproto::make(wallproto::Open);
    open.mode = wallproto::ModeExport;
    open.decoder = wallproto::DecoderCpu;
    const int fd = file.fd();
    m_player->send(open, &fd, 1);
}

void ImageExport::onPacket(const wallproto::Packet &p, FdList &fds)
{
    auto verdict = wallproto::Verdict::Malformed;
    switch (p.kind) {
    case wallproto::Ready:
        verdict = m_intake.ready(p);
        break;
    case wallproto::Buffers:
        return onBuffers(p, fds);
    case wallproto::Frame:
        verdict = m_intake.frame(p, fds.count() > 0, 0);
        if (verdict == wallproto::Verdict::Accept)
            return encode();
        break;
    case wallproto::Error:
        return finish(errorOf(p.code));
    default:
        break;
    }
    if (verdict != wallproto::Verdict::Accept) {
        qWarning("isla: Isla Viewer's export player broke the protocol");
        m_player->kill(); // a breach: at once (onEnd answers "crashed")
        finish(QStringLiteral("crashed"));
    }
}

void ImageExport::onBuffers(const wallproto::Packet &p, FdList &fds)
{
    bool ok = false;
    const Layout layout = Layout::from(p, fds, kExportBox, &ok, Layout::Fit::Within);
    // R G B A, drawn before it was sent: sealed against writes too.
    ok = ok && !layout.dmabuf && layout.fourcc == wallproto::kAbgr8888
         && wallproto::isFrozenMemfd(fds.at(0), layout.bytes());
    if (!ok || m_intake.buffers(p) != wallproto::Verdict::Accept || m_pixels >= 0) {
        qWarning("isla: Isla Viewer's export player sent bad buffers");
        m_player->kill(); // a breach: at once (onEnd answers "crashed")
        return finish(QStringLiteral("crashed"));
    }
    m_layout = layout;
    m_pixels = fds.take(0);
}

// The player is done with its one frame; the encoder takes the memfd.
void ImageExport::encode()
{
    m_timeout.stop();
    m_encoding = true;
    m_player.reset();
    const int fd = m_pixels;
    m_pixels = -1;
    QPointer<ImageExport> self(this);
    PngExport::start(fd, QSize(int(m_layout.width), int(m_layout.height)), m_layout.stride, m_path, [self](bool ok) {
        if (self)
            self->finish(ok ? QString() : QStringLiteral("write"));
    });
}

void ImageExport::finish(const QString &error)
{
    if (m_finished)
        return;
    m_finished = true;
    m_timeout.stop();
    m_player.reset();
    if (!error.isEmpty())
        qWarning().noquote() << "isla: Isla Viewer could not export to" << m_path << ":" << error;
    emit finished(m_path, error.isEmpty(), error);
    deleteLater();
}
