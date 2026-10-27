// ViewErrors: the viewer's file caps, error names, the limit a too-large source crossed and the codec names.
#include "viewerrors.h"

namespace ViewErrors {

VideoFile::Accept pictures()
{
    VideoFile::Accept a;
    a.videos = false;
    a.pictures = true;
    a.maxVideoBytes = 0;
    a.maxPictureBytes = kMaxPictureBytes;
    return a;
}

VideoFile::Accept media()
{
    VideoFile::Accept a;
    a.videos = true;
    a.pictures = true;
    a.maxVideoBytes = kMaxVideoBytes;
    a.maxPictureBytes = kMaxPictureBytes;
    return a;
}

QString name(quint32 code, bool picture)
{
    switch (code) {
    case wallproto::ErrorNotVideo:
        return picture ? QStringLiteral("not-image") : QStringLiteral("not-video");
    case wallproto::ErrorTooLarge:
        return QStringLiteral("too-large");
    case wallproto::ErrorUnsupported:
        return QStringLiteral("unsupported");
    case wallproto::ErrorDecodeFailed:
        return QStringLiteral("damaged");
    case wallproto::ErrorGpuUnavailable:
        return QStringLiteral("gpu");
    case wallproto::ErrorKernel:
        return QStringLiteral("kernel");
    default:
        return QStringLiteral("crashed");
    }
}

QString limit(const wallproto::Packet &p, bool picture)
{
    if (p.code != wallproto::ErrorTooLarge)
        return {};
    const QString size = QStringLiteral("%1x%2").arg(p.width).arg(p.height);
    if (picture) {
        const bool side = p.width > wallproto::kMaxImageSide || p.height > wallproto::kMaxImageSide;
        const bool pixels = quint64(p.width) * p.height > wallproto::kMaxImagePixels;
        return side || pixels ? size : QString();
    }
    if (p.width > wallproto::kMaxWidth || p.height > wallproto::kMaxHeight)
        return size;
    if (p.fpsMilli > wallproto::kMaxFpsMilli)
        return QStringLiteral("%1 fps").arg(qRound(p.fpsMilli / 1000.0));
    if (p.timeUs > wallproto::kMaxTimeUs)
        return QStringLiteral("%1 h").arg(p.timeUs / 3600e6, 0, 'f', 1);
    return {};
}

QString fileLimit(qint64 bytes)
{
    if (bytes >= (qint64(1) << 30))
        return QStringLiteral("%1 GiB").arg(qRound(bytes / double(qint64(1) << 30)));
    return QStringLiteral("%1 MiB").arg(qRound(bytes / double(qint64(1) << 20)));
}

QString codecName(quint32 code, bool picture)
{
    switch (code) {
    case wallproto::CodecH264:
        return QStringLiteral("H.264");
    case wallproto::CodecHevc:
        return QStringLiteral("HEVC");
    case wallproto::CodecVp8:
        return QStringLiteral("VP8");
    case wallproto::CodecVp9:
        return QStringLiteral("VP9");
    case wallproto::CodecAv1:
        return picture ? QStringLiteral("AVIF") : QStringLiteral("AV1");
    case wallproto::CodecPng:
        return QStringLiteral("PNG");
    case wallproto::CodecJpeg:
        return QStringLiteral("JPEG");
    case wallproto::CodecWebp:
        return QStringLiteral("WebP");
    case wallproto::CodecGif:
        return QStringLiteral("GIF");
    default:
        return {};
    }
}

} // namespace ViewErrors
