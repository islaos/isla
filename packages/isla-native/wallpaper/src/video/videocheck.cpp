// VideoCheck: the cache lookup, the one-at-a-time queue of Still players, the thumbnail copied out of the memfd and written as PNG and JSON off the GUI thread.
#include "videocheck.h"

#include "bufferset.h"
#include "launch.h"
#include "scope.h"
#include "videoerrors.h"
#include "videofile.h"

#include <QtCore/qbuffer.h>
#include <QtCore/qcoreapplication.h>
#include <QtCore/qcryptographichash.h>
#include <QtCore/qdir.h>
#include <QtCore/qfile.h>
#include <QtCore/qfileinfo.h>
#include <QtCore/qjsondocument.h>
#include <QtCore/qjsonobject.h>
#include <QtCore/qsavefile.h>
#include <QtCore/qstandardpaths.h>
#include <QtCore/qthreadpool.h>
#include <QtGui/qimage.h>

#include <sys/mman.h>
#include <unistd.h>

namespace {

constexpr int kWidth = 400;
constexpr int kHeight = 225;
constexpr int kTimeoutMs = 20000;

QList<QPointer<VideoCheck>> &queue()
{
    static QList<QPointer<VideoCheck>> q;
    return q;
}

VideoCheck *&running()
{
    static VideoCheck *r = nullptr;
    return r;
}

QString cacheDir()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation)
           + QStringLiteral("/isla/wallpaper/videos");
}

bool save(const QString &path, const QByteArray &bytes)
{
    QSaveFile f(path);
    return f.open(QIODevice::WriteOnly) && f.write(bytes) == bytes.size() && f.commit();
}

} // namespace

VideoCheck::VideoCheck(QObject *parent) : QObject(parent)
{
    m_timeout.setSingleShot(true);
    connect(&m_timeout, &QTimer::timeout, this,
            [this] { finish(QStringLiteral("failed"), QStringLiteral("crashed"), {}, false); });
}

VideoCheck::~VideoCheck()
{
    queue().removeAll(this);
    if (running() == this) {
        running() = nullptr;
        QTimer::singleShot(0, &VideoCheck::next);
    }
    if (m_memfd >= 0)
        close(m_memfd);
}

bool VideoCheck::available() const
{
    return Launch::available();
}

void VideoCheck::setSource(const QString &source)
{
    if (m_source == source)
        return;
    m_source = source;
    emit sourceChanged();
    m_player.reset();
    m_timeout.stop();
    queue().removeAll(this);
    if (running() == this) {
        running() = nullptr;
        QTimer::singleShot(0, &VideoCheck::next);
    }
    begin();
}

void VideoCheck::begin()
{
    m_status.clear();
    m_error.clear();
    m_limit.clear();
    m_thumb.clear();
    m_width = m_height = 0;
    m_fps = 0;
    if (m_source.isEmpty()) {
        emit changed();
        return;
    }
    const VideoFile file = VideoFile::open(m_source);
    if (!file.error().isEmpty()) {
        finish(QStringLiteral("failed"), file.error(),
               file.error() == QLatin1String("too-large") ? QStringLiteral("size") : QString(), false);
        return;
    }
    m_key = QString::fromLatin1(
        QCryptographicHash::hash((m_source + QLatin1Char('\n') + file.identity()).toUtf8(), QCryptographicHash::Sha256)
            .toHex());
    if (loadCached())
        return;
    m_status = QStringLiteral("checking");
    emit changed();
    queue().append(this);
    next();
}

bool VideoCheck::loadCached()
{
    QFile f(cacheDir() + QLatin1Char('/') + m_key + QStringLiteral(".json"));
    if (!f.open(QIODevice::ReadOnly) || f.size() > 4096)
        return false;
    const QJsonObject o = QJsonDocument::fromJson(f.readAll()).object();
    if (o.isEmpty())
        return false;
    m_width = o.value(QStringLiteral("width")).toInt();
    m_height = o.value(QStringLiteral("height")).toInt();
    m_fps = o.value(QStringLiteral("fps")).toDouble();
    m_error = o.value(QStringLiteral("error")).toString();
    m_limit = o.value(QStringLiteral("limit")).toString();
    const QString png = cacheDir() + QLatin1Char('/') + m_key + QStringLiteral(".png");
    if (m_error.isEmpty() && !QFile::exists(png))
        return false;
    m_thumb = m_error.isEmpty() ? png : QString();
    m_status = m_error.isEmpty() ? QStringLiteral("ready") : QStringLiteral("failed");
    emit changed();
    return true;
}

void VideoCheck::next()
{
    if (running())
        return;
    while (!queue().isEmpty()) {
        QPointer<VideoCheck> c = queue().takeFirst();
        if (c) {
            running() = c;
            c->run();
            return;
        }
    }
}

void VideoCheck::run()
{
    // The first spawn waits for the scope's probe.
    if (!Scope::whenDecided(this, [this] { run(); }))
        return;
    VideoFile file = VideoFile::open(m_source);
    if (!file.error().isEmpty()) {
        finish(QStringLiteral("failed"), file.error(), {}, false);
        return;
    }
    m_intake.emplace(kWidth, kHeight, 1, true);
    m_player = PlayerProcess::start(
        0, QStringLiteral("check"), [this](const wallproto::Packet &p, FdList &fds) { onPacket(p, fds); },
        [this](bool) { finish(QStringLiteral("failed"), QStringLiteral("crashed"), {}, false); });
    if (!m_player) {
        finish(QStringLiteral("failed"), QStringLiteral("unavailable"), {}, false);
        return;
    }
    wallproto::Packet open = wallproto::make(wallproto::Open);
    open.mode = wallproto::ModeStill;
    open.decoder = wallproto::DecoderCpu;
    open.width = kWidth;
    open.height = kHeight;
    const int fd = file.fd();
    m_player->send(open, &fd, 1);
    m_timeout.start(kTimeoutMs);
}

void VideoCheck::onPacket(const wallproto::Packet &p, FdList &fds)
{
    if (p.kind == wallproto::Error) {
        // ErrorInternal is the player's own trouble (memory, mpv's start)
        // and ErrorKernel the machine's, not the file's: tried again.
        finish(QStringLiteral("failed"), errorName(p.code), limitOf(p),
               p.code != wallproto::ErrorInternal && p.code != wallproto::ErrorKernel);
        return;
    }
    bool ok = true;
    auto verdict = wallproto::Verdict::Malformed;
    if (p.kind == wallproto::Ready) {
        verdict = m_intake->ready(p);
        m_width = int(p.width);
        m_height = int(p.height);
        m_fps = p.fpsMilli / 1000.0;
        m_durationUs = p.timeUs;
    } else if (p.kind == wallproto::Buffers) {
        const Layout l = Layout::from(p, fds, QSize(kWidth, kHeight), &ok);
        verdict = m_intake->buffers(p);
        m_memfd = ok && verdict == wallproto::Verdict::Accept ? fds.take(0) : -1;
        m_stride = l.stride;
    } else if (p.kind == wallproto::Frame) {
        verdict = m_intake->frame(p, fds.count() > 0, 0);
    }
    if (!ok || verdict != wallproto::Verdict::Accept) {
        m_player->kill();
        finish(QStringLiteral("failed"), QStringLiteral("crashed"), {}, false);
        return;
    }
    if (p.kind == wallproto::Frame)
        thumbnail();
}

// Frame 0 of the one-slot memfd, copied out and stored.
void VideoCheck::thumbnail()
{
    const size_t bytes = size_t(m_stride) * kHeight;
    void *map = mmap(nullptr, bytes, PROT_READ, MAP_SHARED, m_memfd, 0);
    if (map == MAP_FAILED) {
        finish(QStringLiteral("failed"), QStringLiteral("crashed"), {}, false);
        return;
    }
    const QImage image
        = QImage(static_cast<const uchar *>(map), kWidth, kHeight, int(m_stride), QImage::Format_RGBX8888).copy();
    munmap(map, bytes);
    store(image);
}

// The PNG and the facts, written off the GUI thread; ready once on disk.
void VideoCheck::store(const QImage &image)
{
    m_player.reset();
    m_timeout.stop();
    const QString base = cacheDir() + QLatin1Char('/') + m_key;
    const QJsonObject facts{{QStringLiteral("width"), m_width},
                            {QStringLiteral("height"), m_height},
                            {QStringLiteral("fps"), m_fps},
                            {QStringLiteral("durationUs"), double(m_durationUs)}};
    QPointer<VideoCheck> self(this);
    const QString key = m_key;
    QThreadPool::globalInstance()->start([self, image, base, facts, key] {
        QByteArray png;
        {
            QBuffer buf(&png);
            image.convertToFormat(QImage::Format_RGB32).save(&buf, "PNG");
        }
        const bool ok = QDir().mkpath(QFileInfo(base).absolutePath()) && save(base + QStringLiteral(".png"), png)
                        && save(base + QStringLiteral(".json"), QJsonDocument(facts).toJson(QJsonDocument::Compact));
        QMetaObject::invokeMethod(QCoreApplication::instance(), [self, ok, base, key] {
            if (!self || self->m_key != key)
                return;
            self->m_thumb = ok ? base + QStringLiteral(".png") : QString();
            self->finish(ok ? QStringLiteral("ready") : QStringLiteral("failed"),
                         ok ? QString() : QStringLiteral("crashed"), {}, false);
        });
    });
}

void VideoCheck::finish(const QString &status, const QString &error, const QString &limit, bool cache)
{
    m_player.reset();
    m_timeout.stop();
    if (m_memfd >= 0)
        close(m_memfd);
    m_memfd = -1;
    m_status = status;
    m_error = error;
    m_limit = limit;
    if (cache && !m_key.isEmpty() && QDir().mkpath(cacheDir())) {
        const QJsonObject o{{QStringLiteral("error"), error}, {QStringLiteral("limit"), limit}};
        save(cacheDir() + QLatin1Char('/') + m_key + QStringLiteral(".json"),
             QJsonDocument(o).toJson(QJsonDocument::Compact));
    }
    emit changed();
    if (running() == this) {
        running() = nullptr;
        QTimer::singleShot(0, &VideoCheck::next);
    }
}
