// The names QML sees for the player's error codes, and which limit a too-large video crossed.
#pragma once

#include <QtCore/qstring.h>

#include "wallproto.h"

inline QString errorName(quint32 code)
{
    switch (code) {
    case wallproto::ErrorNotVideo:
        return QStringLiteral("not-video");
    case wallproto::ErrorTooLarge:
        return QStringLiteral("too-large");
    case wallproto::ErrorUnsupported:
        return QStringLiteral("unsupported");
    case wallproto::ErrorDecodeFailed:
        return QStringLiteral("decode-failed");
    case wallproto::ErrorGpuUnavailable:
        return QStringLiteral("gpu-unavailable");
    case wallproto::ErrorKernel:
        return QStringLiteral("old-kernel");
    default:
        return QStringLiteral("crashed");
    }
}

// From the probed facts an Error carries: "resolution", "rate",
// "duration", or "" when they cross none.
inline QString limitOf(const wallproto::Packet &p)
{
    if (p.code != wallproto::ErrorTooLarge)
        return {};
    if (p.width > wallproto::kMaxWidth || p.height > wallproto::kMaxHeight)
        return QStringLiteral("resolution");
    if (p.fpsMilli > wallproto::kMaxFpsMilli)
        return QStringLiteral("rate");
    if (p.timeUs > wallproto::kMaxTimeUs)
        return QStringLiteral("duration");
    return {};
}
