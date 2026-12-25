// PosterWriter: the poster's path from its key, the grab, the PNG written atomically on the thread pool, and one write per path across every writer.
#include "posterwriter.h"

#include <QtCore/qcoreapplication.h>
#include <QtCore/qcryptographichash.h>
#include <QtCore/qdir.h>
#include <QtCore/qfileinfo.h>
#include <QtCore/qhash.h>
#include <QtCore/qpointer.h>
#include <QtCore/qsavefile.h>
#include <QtCore/qstandardpaths.h>
#include <QtCore/qthreadpool.h>
#include <QtGui/qimage.h>
#include <QtQuick/qquickitemgrabresult.h>

namespace {

QString postersDir()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation)
           + QStringLiteral("/isla/wallpaper/posters");
}

// Opaque RGB: a wallpaper has no alpha, and the PNG is a third smaller.
// QSaveFile writes a temporary file of its own and renames it over the
// poster, so a reader never sees half a file and two writers never
// truncate or remove each other's.
bool writePng(const QImage &image, const QString &path)
{
    if (!QDir().mkpath(QFileInfo(path).absolutePath()))
        return false;
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly))
        return false;
    if (!image.convertToFormat(QImage::Format_RGB32).save(&file, "PNG")) {
        file.cancelWriting();
        return false;
    }
    return file.commit();
}

// A writer waiting on a path, with what it would grab itself.
struct Waiter
{
    QPointer<PosterWriter> writer;
    QPointer<QQuickItem> item;
    QSize size;
};

// One path being written: the grab (held here, and only here, so its
// image is freed once the job ends) and every writer waiting on it, the
// one that grabs first.
struct Job
{
    QSharedPointer<QQuickItemGrabResult> grab;
    QList<Waiter> waiters;
};

// The paths being written, for the whole process: each output has its own
// PosterWriter, and two outputs of one size share a key. GUI thread only.
QHash<QString, Job> &inFlight()
{
    static QHash<QString, Job> paths;
    return paths;
}

// Lets the grab go after the signal it may be inside of has returned.
void release(QSharedPointer<QQuickItemGrabResult> grab)
{
    QMetaObject::invokeMethod(QCoreApplication::instance(), [grab]() mutable { grab.reset(); }, Qt::QueuedConnection);
}

} // namespace

PosterWriter::PosterWriter(QObject *parent) : QObject(parent) {}

QString PosterWriter::pathFor(const QString &key) const
{
    const QByteArray hash = QCryptographicHash::hash(key.toUtf8(), QCryptographicHash::Sha256).toHex();
    return postersDir() + QLatin1Char('/') + QString::fromLatin1(hash) + QStringLiteral(".png");
}

void PosterWriter::save(QQuickItem *item, const QString &key, const QSize &size)
{
    const QString path = pathFor(key);
    auto &paths = inFlight();
    if (paths.contains(path)) {
        paths[path].waiters.append({this, item, size});
        return;
    }
    if (QFileInfo::exists(path)) {
        QMetaObject::invokeMethod(this, [this, key, path] { emit saved(key, path); }, Qt::QueuedConnection);
        return;
    }
    const QSharedPointer<QQuickItemGrabResult> grab
        = item && size.isValid() && !size.isEmpty() ? item->grabToImage(size) : nullptr;
    if (!grab) {
        QMetaObject::invokeMethod(this, [this, key] { emit failed(key); }, Qt::QueuedConnection);
        return;
    }
    paths.insert(path, {grab, {{this, item, size}}});
    // The connections live as long as the grab (their context), and hold
    // no reference to it. A writer destroyed before the frame (its key
    // changed) still lets the waiting ones hear the result. An item that
    // leaves its window or the scene before the frame (a Loader dropping
    // it, deleted only later) would grab as garbage: the job is dropped and
    // a waiter grabs its own item instead.
    QQuickItemGrabResult *result = grab.data();
    QObject::connect(result, &QQuickItemGrabResult::ready, result, [result, key, path] {
        if (inFlight().value(path).grab.data() != result)
            return;
        const QImage image = result->image();
        release(inFlight()[path].grab);
        inFlight()[path].grab.reset();
        QThreadPool::globalInstance()->start([image, key, path] {
            const bool ok = !image.isNull() && writePng(image, path);
            QMetaObject::invokeMethod(
                QCoreApplication::instance(), [key, path, ok] { finish(key, path, ok); }, Qt::QueuedConnection);
        });
    });
    const auto drop = [result, key, path] {
        if (inFlight().value(path).grab.data() == result)
            abandon(key, path);
    };
    QObject::connect(item, &QObject::destroyed, result, drop);
    QObject::connect(item, &QQuickItem::windowChanged, result, drop);
    QObject::connect(item, &QQuickItem::parentChanged, result, drop);
}

// The grabbed item went before its frame (a key change recreated it): the
// next live waiter still in a window grabs its own item instead, the rest
// wait on it.
void PosterWriter::abandon(const QString &key, const QString &path)
{
    Job job = inFlight().take(path);
    release(job.grab);
    for (const Waiter &w : std::as_const(job.waiters)) {
        if (w.writer && w.item && w.item->window() && w.item->parentItem())
            w.writer->save(w.item, key, w.size);
    }
}

// Every writer still waiting on `path` hears the result.
void PosterWriter::finish(const QString &key, const QString &path, bool ok)
{
    const Job job = inFlight().take(path);
    for (const Waiter &w : job.waiters) {
        if (!w.writer)
            continue;
        if (ok)
            emit w.writer->saved(key, path);
        else
            emit w.writer->failed(key);
    }
}
