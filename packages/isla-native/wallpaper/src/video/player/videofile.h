// VideoFile: a video opened for the player after Isla's own checks: a regular file (never through a link) of at most 1 GiB whose first bytes are ISO-BMFF or Matroska.
#pragma once

#include <QtCore/qstring.h>

// Isla never parses the video beyond its first 64 bytes: the magic bytes
// pick the containers the player's demuxer whitelist takes (mov and mp4's
// ISO-BMFF brands, Matroska and WebM); the extension only lists the file.
// The fd goes to the sandboxed player, which has no path to the file.
class VideoFile
{
public:
    static constexpr qint64 kMaxBytes = qint64(1) << 30;

    VideoFile() = default;
    VideoFile(const VideoFile &) = delete;
    VideoFile &operator=(const VideoFile &) = delete;
    VideoFile(VideoFile &&other) noexcept;
    VideoFile &operator=(VideoFile &&other) noexcept;
    ~VideoFile();

    // `path`, or a Workshop item's `<content dir>/./<id>/<file>`: then
    // everything after `/./` resolves beneath the content dir, through no
    // symlink.
    static VideoFile open(const QString &path);

    // Read only, close-on-exec, at offset 0; -1 on an error.
    int fd() const { return m_fd; }
    int take();
    // "" when it may play, else "missing", "not-video" or "too-large".
    QString error() const { return m_error; }
    // The file as it is now (device, inode, size, modification time), so
    // a cache key changes when the file does.
    QString identity() const { return m_identity; }
    qint64 size() const { return m_size; }

private:
    int m_fd = -1;
    QString m_error;
    QString m_identity;
    qint64 m_size = 0;
};
