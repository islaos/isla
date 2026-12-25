// PngExport: the memfd mapped read only on a pool thread, wrapped as an RGBA image (straight alpha), saved through QSaveFile, and the answer queued back to the GUI thread.
#include "pngexport.h"

#include <QtCore/qcoreapplication.h>
#include <QtCore/qdir.h>
#include <QtCore/qfileinfo.h>
#include <QtCore/qsavefile.h>
#include <QtCore/qthreadpool.h>
#include <QtGui/qimage.h>

#include <sys/mman.h>
#include <unistd.h>

namespace {

bool write(int memfd, QSize size, quint32 stride, const QString &path)
{
    const size_t bytes = size_t(stride) * size_t(size.height());
    void *map = mmap(nullptr, bytes, PROT_READ, MAP_SHARED, memfd, 0);
    if (map == MAP_FAILED)
        return false;
    bool ok = false;
    {
        // AB24: R, G, B, A, straight; the image never owns the map.
        const QImage image(static_cast<const uchar *>(map), size.width(), size.height(), qsizetype(stride),
                           QImage::Format_RGBA8888);
        QDir().mkpath(QFileInfo(path).absolutePath());
        QSaveFile file(path);
        ok = file.open(QIODevice::WriteOnly) && image.save(&file, "PNG") && file.commit();
    }
    munmap(map, bytes);
    return ok;
}

} // namespace

namespace PngExport {

void start(int memfd, QSize size, quint32 stride, const QString &path, std::function<void(bool ok)> done)
{
    QThreadPool::globalInstance()->start([memfd, size, stride, path, done = std::move(done)] {
        const bool ok = write(memfd, size, stride, path);
        close(memfd);
        // The application outlives every pool job's answer.
        QMetaObject::invokeMethod(QCoreApplication::instance(), [done, ok] { done(ok); }, Qt::QueuedConnection);
    });
}

} // namespace PngExport
