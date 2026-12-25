// FileOpen: VideoFile::open on a worker thread, so a file on a stalled mount never blocks the GUI thread, its answer queued back to the GUI thread.
#pragma once

#include <QtCore/qobject.h>

#include <functional>

#include "videofile.h"

namespace FileOpen {

// Opens `path` (VideoFile::open with `accept`) off the GUI thread, then
// calls `done` with it on the GUI thread, unless `context` is gone by
// then (the file closes unseen). The caller drops an answer it no longer
// wants (a generation counter); the file closes when `done` returns
// unless `done` took its fd.
void start(QObject *context, const QString &path, const VideoFile::Accept &accept,
           std::function<void(VideoFile &file)> done);

} // namespace FileOpen
