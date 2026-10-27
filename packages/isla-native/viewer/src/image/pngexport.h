// PngExport: the decoded pixels of an Export memfd written as a PNG, alpha kept, on the global thread pool.
#pragma once

#include <QtCore/qsize.h>
#include <QtCore/qstring.h>

#include <functional>

namespace PngExport {

// Takes `memfd` (rows of `stride` bytes, R G B A straight); maps it on a pool thread,
// makes `path`'s missing folders and writes the PNG through a temporary
// file renamed into place. `done` runs on the GUI thread.
void start(int memfd, QSize size, quint32 stride, const QString &path, std::function<void(bool ok)> done);

} // namespace PngExport
