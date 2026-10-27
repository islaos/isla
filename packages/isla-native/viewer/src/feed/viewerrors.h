// The names Isla.Viewer's items give the player's errors, the caps of the files they open, and what a too-large source crossed.
#pragma once

#include <QtCore/qstring.h>

#include "videofile.h"
#include "wallproto.h"

namespace ViewErrors {

// The viewer's caps (the wallpaper keeps VideoFile::kMaxBytes).
constexpr qint64 kMaxPictureBytes = qint64(256) << 20;
constexpr qint64 kMaxVideoBytes = qint64(64) << 30;

// Pictures only (ViewImage), or videos and animated pictures (ViewVideo).
VideoFile::Accept pictures();
VideoFile::Accept media();

// "not-image" or "not-video", "too-large", "unsupported", "damaged",
// "gpu", "kernel", or "crashed".
QString name(quint32 code, bool picture);
// For "too-large": the source's size ("20000x20000"), its rate
// ("300 fps") or length ("7.5 h"), or "" when it crossed none of them.
QString limit(const wallproto::Packet &p, bool picture);
// A file above its cap: its own size ("300 MiB", "70 GiB").
QString fileLimit(qint64 bytes);
// The codec's name ("H.264", "PNG", ...); AVIF is AV1 in a picture.
QString codecName(quint32 code, bool picture);

} // namespace ViewErrors
