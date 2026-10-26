// VideoFile: open, fstat and the magic bytes of ISO-BMFF (its ftyp brands) and EBML (DocType webm or matroska).
#include "videofile.h"

#include <cerrno>
#include <cstring>
#include <fcntl.h>
#include <linux/openat2.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <unistd.h>

namespace {

constexpr int kHead = 64;

quint32 be32(const unsigned char *b)
{
    return (quint32(b[0]) << 24) | (quint32(b[1]) << 16) | (quint32(b[2]) << 8) | quint32(b[3]);
}

// `ftyp` first, a sane box size, and a major brand mp4 and mov files use.
bool isoBmff(const unsigned char *b, int n)
{
    static const char *const brands[] = {"isom", "iso2", "iso3", "iso4", "iso5", "iso6", "mp41", "mp42",
                                         "avc1", "hvc1", "av01", "M4V ", "dash", "MSNV", "qt  "};
    if (n < 16 || std::memcmp(b + 4, "ftyp", 4) != 0)
        return false;
    const quint32 size = be32(b);
    if (size < 16 || size > 256)
        return false;
    for (const char *brand : brands)
        if (std::memcmp(b + 8, brand, 4) == 0)
            return true;
    return false;
}

// The EBML header, then its DocType element (0x4282) with a one byte size
// and "webm" or "matroska" in the first 64 bytes.
bool ebml(const unsigned char *b, int n)
{
    static const unsigned char magic[] = {0x1a, 0x45, 0xdf, 0xa3};
    if (n < 8 || std::memcmp(b, magic, 4) != 0)
        return false;
    for (int i = 4; i + 3 < n; i++) {
        if (b[i] != 0x42 || b[i + 1] != 0x82 || (b[i + 2] & 0x80) == 0)
            continue;
        const int len = b[i + 2] & 0x7f;
        const unsigned char *s = b + i + 3;
        if (i + 3 + len > n)
            return false;
        return (len == 4 && std::memcmp(s, "webm", 4) == 0) || (len == 8 && std::memcmp(s, "matroska", 8) == 0);
    }
    return false;
}

// A regular file opened for reading, -errno on a failure. O_NONBLOCK:
// nothing here can block the GUI thread.
int openRegular(int dirfd, const char *name)
{
    struct stat st;
    if (fstatat(dirfd, name, &st, AT_SYMLINK_NOFOLLOW) != 0)
        return -ENOENT;
    if (!S_ISREG(st.st_mode))
        return -EINVAL;
    const int fd = openat(dirfd, name, O_RDONLY | O_CLOEXEC | O_NOCTTY | O_NONBLOCK | O_NOFOLLOW);
    return fd < 0 ? -errno : fd;
}

// The entry `path` names in its folder, opened only if it is a regular
// file itself: checked without following it (a symlink, a FIFO or a device
// named .mp4 is never opened), then opened from the folder's fd with
// O_NOFOLLOW, so it cannot turn into a link in between. -errno on a failure.
int openEntry(const QString &path)
{
    const int slash = path.lastIndexOf(QLatin1Char('/'));
    const QByteArray dir = (slash > 0 ? path.left(slash) : QStringLiteral("/")).toLocal8Bit();
    const QByteArray name = path.mid(slash + 1).toLocal8Bit();
    const int dirfd = ::open(dir.constData(), O_PATH | O_DIRECTORY | O_CLOEXEC);
    if (dirfd < 0)
        return -ENOENT;
    const int fd = openRegular(dirfd, name.constData());
    close(dirfd);
    return fd;
}

// A Workshop item's video, `root/./rel` (docs/wallpaper/README.md,
// "Workshop"): everything after the `/./` resolves from the root's fd,
// beneath it, through no symlink at all, so the file is always inside its
// item, whatever the tree became since isla-system listed it. Found as an
// O_PATH fd first (opening a device has side effects), then reopened
// through it only when it is a regular file: the same inode, no race.
// -errno on a failure.
int openBeneath(const QString &root, const QString &rel)
{
    const int rootfd = ::open(root.toLocal8Bit().constData(), O_PATH | O_DIRECTORY | O_CLOEXEC);
    if (rootfd < 0)
        return -ENOENT;
    struct open_how how = {};
    how.flags = O_PATH | O_CLOEXEC | O_NOFOLLOW;
    how.resolve = RESOLVE_BENEATH | RESOLVE_NO_SYMLINKS | RESOLVE_NO_MAGICLINKS | RESOLVE_NO_XDEV;
    const int found = int(syscall(SYS_openat2, rootfd, rel.toLocal8Bit().constData(), &how, sizeof how));
    const int error = errno;
    close(rootfd);
    if (found < 0)
        return error == ENOENT ? -ENOENT : -EINVAL;
    struct stat st;
    int fd = -EINVAL;
    if (fstat(found, &st) == 0 && S_ISREG(st.st_mode)) {
        const QByteArray self = QByteArray("/proc/self/fd/") + QByteArray::number(found);
        fd = ::open(self.constData(), O_RDONLY | O_CLOEXEC | O_NOCTTY | O_NONBLOCK);
        if (fd < 0)
            fd = -EINVAL;
    }
    close(found);
    return fd;
}

// A path, or a Workshop item's `root/./rel`.
int openPath(const QString &path)
{
    const QLatin1String mark("/./");
    const int at = path.indexOf(mark);
    return at > 0 ? openBeneath(path.left(at), path.mid(at + mark.size())) : openEntry(path);
}

} // namespace

VideoFile::VideoFile(VideoFile &&other) noexcept
{
    *this = std::move(other);
}

VideoFile &VideoFile::operator=(VideoFile &&other) noexcept
{
    if (this != &other) {
        if (m_fd >= 0)
            close(m_fd);
        m_fd = other.take();
        m_error = other.m_error;
        m_identity = other.m_identity;
        m_size = other.m_size;
    }
    return *this;
}

VideoFile::~VideoFile()
{
    if (m_fd >= 0)
        close(m_fd);
}

int VideoFile::take()
{
    const int fd = m_fd;
    m_fd = -1;
    return fd;
}

VideoFile VideoFile::open(const QString &path)
{
    VideoFile f;
    const int fd = openPath(path);
    struct stat st;
    if (fd < 0 || fstat(fd, &st) != 0 || !S_ISREG(st.st_mode)) {
        if (fd >= 0)
            close(fd);
        f.m_error = fd == -ENOENT ? QStringLiteral("missing") : QStringLiteral("not-video");
        return f;
    }
    f.m_size = st.st_size;
    f.m_identity = QStringLiteral("%1:%2:%3:%4.%5")
                       .arg(st.st_dev)
                       .arg(st.st_ino)
                       .arg(st.st_size)
                       .arg(st.st_mtim.tv_sec)
                       .arg(st.st_mtim.tv_nsec);
    unsigned char head[kHead];
    const ssize_t n = pread(fd, head, sizeof head, 0);
    if (st.st_size > kMaxBytes)
        f.m_error = QStringLiteral("too-large");
    else if (n <= 0 || (!isoBmff(head, int(n)) && !ebml(head, int(n))))
        f.m_error = QStringLiteral("not-video");
    if (!f.m_error.isEmpty()) {
        close(fd);
        return f;
    }
    // Back to blocking reads for the player.
    fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) & ~O_NONBLOCK);
    f.m_fd = fd;
    return f;
}
