// VideoFile: a video (or, for Isla.Viewer, a picture) opened for the player after Isla's own checks: a regular file (never through a link) under a size cap whose first bytes are a kind it accepts.
#pragma once

#include <QtCore/qstring.h>

#include "mediamagic.h"

// Isla never parses the file beyond its first 64 bytes: the magic bytes
// pick the containers the player's demuxer whitelist takes (mov and mp4's
// ISO-BMFF brands, Matroska and WebM, and with `pictures` PNG, JPEG, GIF,
// WebP and AVIF); the extension only lists the file. The fd goes to the
// sandboxed player, which has no path to the file.
class VideoFile
{
public:
    // The wallpaper's cap.
    static constexpr qint64 kMaxBytes = qint64(1) << 30;

    // What may open, and each kind's size cap.
    struct Accept
    {
        bool videos = true;
        bool pictures = false;
        qint64 maxVideoBytes = kMaxBytes;
        qint64 maxPictureBytes = 0;
    };

    VideoFile() = default;
    VideoFile(const VideoFile &) = delete;
    VideoFile &operator=(const VideoFile &) = delete;
    VideoFile(VideoFile &&other) noexcept;
    VideoFile &operator=(VideoFile &&other) noexcept;
    ~VideoFile();

    // `path`, or a Workshop item's `<content dir>/./<id>/<file>`: then
    // everything after `/./` resolves beneath the content dir, through no
    // symlink. Blocking file I/O: it waits as long as the file's mount
    // does (any thread; Isla.Viewer calls it off the GUI thread).
    static VideoFile open(const QString &path, const Accept &accept);
    // A video under the wallpaper's cap.
    static VideoFile open(const QString &path);

    // Read only, close-on-exec, at offset 0; -1 on an error.
    int fd() const { return m_fd; }
    int take();
    // "" when it may play, else "missing", "too-large", or "not-video"
    // ("not-image" when only pictures are accepted).
    QString error() const { return m_error; }
    MediaMagic::Kind kind() const { return m_kind; }
    // The file as it is now (device, inode, size, modification time), so
    // a cache key changes when the file does.
    QString identity() const { return m_identity; }
    qint64 size() const { return m_size; }

private:
    int m_fd = -1;
    QString m_error;
    QString m_identity;
    qint64 m_size = 0;
    MediaMagic::Kind m_kind = MediaMagic::Kind::None;
};
