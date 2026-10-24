// InkExport: the crop, the PNG encoding and the writes, on a pool thread.
#include "inkexport.h"

#include <QtCore/qbuffer.h>
#include <QtCore/qcoreapplication.h>
#include <QtCore/qdir.h>
#include <QtCore/qfileinfo.h>
#include <QtCore/qpointer.h>
#include <QtCore/qsavefile.h>
#include <QtCore/qthreadpool.h>
#include <QtGui/qimage.h>
#include <QtGui/qimagewriter.h>

namespace {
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

// The PNG once, then the same bytes to every path.
QString writeAll(const QImage &image, const QStringList &paths, bool keep, QStringList &done)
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
        if (!file.open(QIODevice::WriteOnly) || file.write(png) != png.size() || !file.commit())
            return QStringLiteral("cannot write %1: %2").arg(path, file.errorString());
        done << path;
    }
    return {};
}
} // namespace

InkExport::InkExport(QObject *parent) : QObject(parent) {}

bool InkExport::write(const QVariant &image, const QRect &crop, const QStringList &paths, bool keep)
{
    const QImage source = image.value<QImage>();
    if (m_busy || source.isNull() || paths.isEmpty())
        return false;
    m_busy = true;
    emit busyChanged();
    QPointer<InkExport> self(this);
    QThreadPool::globalInstance()->start([self, source, crop, paths, keep] {
        // The capture under the strokes is opaque: no alpha channel to
        // encode.
        const QRect area = crop.isEmpty() ? source.rect() : crop.intersected(source.rect());
        const QImage out = source.copy(area).convertToFormat(QImage::Format_RGB32);
        QStringList done;
        const QString error = writeAll(out, paths, keep, done);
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
