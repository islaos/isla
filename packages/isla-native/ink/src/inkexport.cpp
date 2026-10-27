// InkExport: the crop, the PNG encoding and the writes, on a pool thread.
#include "inkexport.h"

#include <QtCore/qbuffer.h>
#include <QtCore/qcoreapplication.h>
#include <QtCore/qdir.h>
#include <QtCore/qfile.h>
#include <QtCore/qfileinfo.h>
#include <QtCore/qpointer.h>
#include <QtCore/qsavefile.h>
#include <QtCore/qthreadpool.h>
#include <QtGui/qimage.h>
#include <QtGui/qimagewriter.h>

#include <fcntl.h>
#include <sys/stat.h>

namespace {
const QString kChanged = QStringLiteral("the file changed since it was saved");

QString identity(const QString &path)
{
    struct stat st {};
    const QByteArray local = QFile::encodeName(path);
    if (local.isEmpty() || fstatat(AT_FDCWD, local.constData(), &st, AT_SYMLINK_NOFOLLOW) != 0 || !S_ISREG(st.st_mode))
        return {};
    const qint64 mtimeNs = qint64(st.st_mtim.tv_sec) * 1000000000 + st.st_mtim.tv_nsec;
    return QStringLiteral("%1:%2:%3:%4")
        .arg(quint64(st.st_dev))
        .arg(quint64(st.st_ino))
        .arg(qint64(st.st_size))
        .arg(mtimeNs);
}

QString freePath(const QString &path)
{
    if (!QFileInfo::exists(path))
        return path;
    const QFileInfo info(path);
    const QString stem = info.dir().filePath(info.completeBaseName());
    const QString suffix = info.suffix().isEmpty() ? QString() : QLatin1Char('.') + info.suffix();
    for (int n = 2;; ++n) {
        const QString next = QStringLiteral("%1 %2%3").arg(stem).arg(n).arg(suffix);
        if (!QFileInfo::exists(next))
            return next;
    }
}

// A shot is opaque and stays RGB; a picture with any see-through pixel
// keeps its alpha (straight, as PNG stores it).
QImage flatten(const QImage &image)
{
    if (!image.hasAlphaChannel())
        return image.convertToFormat(QImage::Format_RGB32);
    QImage argb = image.convertToFormat(QImage::Format_ARGB32);
    for (int y = 0; y < argb.height(); ++y) {
        const auto *row = reinterpret_cast<const QRgb *>(argb.constScanLine(y));
        for (int x = 0; x < argb.width(); ++x) {
            if (qAlpha(row[x]) != 255)
                return argb;
        }
    }
    return argb.convertToFormat(QImage::Format_RGB32);
}

// The PNG once, then the same bytes to every path. A non-empty `expect`
// is the identity paths[0] must still have right before the rename.
QString writeAll(const QImage &image, const QStringList &paths, bool keep, const QString &expect, QStringList &done)
{
    QByteArray png;
    {
        QBuffer buffer(&png);
        buffer.open(QIODevice::WriteOnly);
        QImageWriter writer(&buffer, "png");
        if (!writer.write(image))
            return writer.errorString();
    }
    for (const QString &wanted : paths) {
        if (!QDir().mkpath(QFileInfo(wanted).absolutePath()))
            return QStringLiteral("cannot make the folder of %1").arg(wanted);
        const QString path = keep ? freePath(wanted) : wanted;
        QSaveFile file(path);
        if (!file.open(QIODevice::WriteOnly) || file.write(png) != png.size())
            return QStringLiteral("cannot write %1: %2").arg(path, file.errorString());
        if (done.isEmpty() && !expect.isEmpty() && identity(path) != expect) {
            file.cancelWriting();
            return kChanged;
        }
        if (!file.commit())
            return QStringLiteral("cannot write %1: %2").arg(path, file.errorString());
        done << path;
    }
    return {};
}
} // namespace

InkExport::InkExport(QObject *parent) : QObject(parent) {}

QString InkExport::identityOf(const QString &path)
{
    return identity(path);
}

bool InkExport::write(const QVariant &image, const QRect &crop, const QStringList &paths, bool keep,
                      const QString &expect)
{
    const QImage source = image.value<QImage>();
    if (m_busy || source.isNull() || paths.isEmpty())
        return false;
    m_busy = true;
    emit busyChanged();
    QPointer<InkExport> self(this);
    QThreadPool::globalInstance()->start([self, source, crop, paths, keep, expect] {
        const QRect area = crop.isEmpty() ? source.rect() : crop.intersected(source.rect());
        const QImage out = flatten(source.copy(area));
        QStringList done;
        const QString error = writeAll(out, paths, keep, expect, done);
        if (error == kChanged)
            done = paths;
        QMetaObject::invokeMethod(
            QCoreApplication::instance(),
            [self, done, error] {
                if (!self)
                    return;
                self->m_busy = false;
                emit self->busyChanged();
                emit self->written(error.isEmpty(), done, error);
            },
            Qt::QueuedConnection);
    });
    return true;
}
