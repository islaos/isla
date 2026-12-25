// FileOpen: VideoFile::open on the viewer's own pool, the file handed back through a queued call guarded by a QPointer to its context.
#include "fileopen.h"

#include <QtCore/qcoreapplication.h>
#include <QtCore/qpointer.h>
#include <QtCore/qthreadpool.h>

#include <memory>

namespace {

// Its own pool, never destroyed: an open stuck on a dead mount holds one
// of its threads, not one of Qt's global pool, and never holds up exit.
QThreadPool *pool()
{
    static QThreadPool *p = [] {
        auto *created = new QThreadPool;
        created->setMaxThreadCount(4);
        return created;
    }();
    return p;
}

} // namespace

namespace FileOpen {

void start(QObject *context, const QString &path, const VideoFile::Accept &accept,
           std::function<void(VideoFile &file)> done)
{
    QPointer<QObject> guard(context);
    pool()->start([guard, path, accept, done = std::move(done)] {
        auto file = std::make_shared<VideoFile>(VideoFile::open(path, accept));
        // The application outlives every answer; the context may not.
        QMetaObject::invokeMethod(
            QCoreApplication::instance(),
            [guard, done, file] {
                if (guard)
                    done(*file);
            },
            Qt::QueuedConnection);
    });
}

} // namespace FileOpen
