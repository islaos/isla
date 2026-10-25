// The player's protocol: each direction's packet checks, sending and receiving with fds, and the fd kind checks Isla runs.
#include "wallproto.h"

#include <cerrno>
#include <cstdio>
#include <cstring>
#include <fcntl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/uio.h>
#include <unistd.h>

namespace wallproto {

namespace {

bool sizeOk(uint32_t w, uint32_t h, uint32_t min)
{
    return w >= min && h >= min && w <= kMaxWidth && h <= kMaxHeight;
}

bool timeOk(int64_t us)
{
    return us >= 0 && us <= kMaxTimeUs;
}

bool openOk(const Packet &p, int fds)
{
    if (fds != 1 || (p.flags & ~kOpenFlags) != 0 || !sizeOk(p.width, p.height, kMinSize) || !timeOk(p.timeUs))
        return false;
    if (p.decoder > DecoderCpu)
        return false;
    if (p.mode == ModePlay)
        return p.device >= kMinRenderMinor && p.device <= kMaxRenderMinor;
    return (p.mode == ModePreview || p.mode == ModeStill) && p.device == 0 && (p.flags & kFlagPreroll) == 0;
}

bool readyOk(const Packet &p, int fds)
{
    return fds == 0 && sizeOk(p.width, p.height, 1) && p.code >= CodecH264 && p.code <= CodecAv1
           && (p.decoder == DecoderGpu || p.decoder == DecoderCpu) && p.fpsMilli <= kMaxFpsMilli && timeOk(p.timeUs);
}

// The rows fit the buffer: a stride holds at least a row of 4 byte
// pixels and at most twice that plus a page (a driver's padding), the
// offset at most a page.
bool layoutOk(const Packet &p)
{
    const uint64_t row = uint64_t(p.width) * 4;
    return sizeOk(p.width, p.height, kMinSize) && p.stride >= row && p.stride <= row * 2 + 4096 && p.offset <= 4096
           && (p.fourcc == kAbgr8888 || p.fourcc == kXbgr8888);
}

bool buffersOk(const Packet &p, int fds)
{
    if (!layoutOk(p))
        return false;
    if (p.mode == TransportDmabuf)
        return p.index == kPool && fds == int(kPool);
    return p.mode == TransportMemfd && fds == 1 && p.index >= 1 && p.index <= kMaxSlots && p.modifier == 0
           && p.offset == 0;
}

} // namespace

Packet make(Kind kind)
{
    Packet p;
    std::memset(&p, 0, sizeof p);
    p.magic = kMagic;
    p.kind = kind;
    return p;
}

bool checkForPlayer(const Packet &p, int fds)
{
    if (p.magic != kMagic || fds < 0)
        return false;
    switch (p.kind) {
    case Open:
        return openOk(p, fds);
    case Release:
        return p.index < kPool && fds <= 1;
    case Play:
    case Fallback:
    case Quit:
        return fds == 0;
    default:
        return false;
    }
}

bool checkForIsla(const Packet &p, int fds)
{
    if (p.magic != kMagic || fds < 0)
        return false;
    switch (p.kind) {
    case Ready:
        return readyOk(p, fds);
    case Buffers:
        return buffersOk(p, fds);
    case Frame:
        return p.index < kMaxSlots && fds <= 1 && timeOk(p.timeUs);
    case Error:
        return fds == 0 && p.code >= ErrorNotVideo && p.code <= ErrorKernel;
    default:
        return false;
    }
}

bool send(int sock, const Packet &p, const int *fds, int count)
{
    if (count < 0 || count > int(kMaxFds))
        return false;
    iovec iov = {const_cast<Packet *>(&p), sizeof p};
    alignas(cmsghdr) char control[CMSG_SPACE(sizeof(int) * kMaxFds)];
    msghdr msg = {};
    msg.msg_iov = &iov;
    msg.msg_iovlen = 1;
    if (count > 0) {
        std::memset(control, 0, sizeof control);
        msg.msg_control = control;
        msg.msg_controllen = CMSG_SPACE(sizeof(int) * count);
        cmsghdr *c = CMSG_FIRSTHDR(&msg);
        c->cmsg_level = SOL_SOCKET;
        c->cmsg_type = SCM_RIGHTS;
        c->cmsg_len = CMSG_LEN(sizeof(int) * count);
        std::memcpy(CMSG_DATA(c), fds, sizeof(int) * count);
    }
    ssize_t n;
    do
        n = sendmsg(sock, &msg, MSG_NOSIGNAL);
    while (n < 0 && errno == EINTR);
    return n == ssize_t(sizeof p);
}

namespace {

// Every fd in the control data, into `fds` up to kMaxFds; false when there
// were more, or anything but SCM_RIGHTS (the extra ones closed).
bool collectFds(msghdr &msg, int *fds, int *count)
{
    bool ok = (msg.msg_flags & MSG_CTRUNC) == 0;
    for (cmsghdr *c = CMSG_FIRSTHDR(&msg); c; c = CMSG_NXTHDR(&msg, c)) {
        if (c->cmsg_level != SOL_SOCKET || c->cmsg_type != SCM_RIGHTS) {
            ok = false;
            continue;
        }
        const size_t n = (c->cmsg_len - CMSG_LEN(0)) / sizeof(int);
        for (size_t i = 0; i < n; i++) {
            int fd;
            std::memcpy(&fd, CMSG_DATA(c) + i * sizeof(int), sizeof fd);
            if (*count < int(kMaxFds)) {
                fds[(*count)++] = fd;
            } else {
                close(fd);
                ok = false;
            }
        }
    }
    return ok;
}

} // namespace

Received receive(int sock, Packet *p, int *fds, int *count, bool wait)
{
    *count = 0;
    // One byte more than a packet: a longer datagram shows as MSG_TRUNC.
    char data[sizeof(Packet) + 1];
    iovec iov = {data, sizeof data};
    // Room for a few fds more than allowed, so too many arrive (and are
    // closed) instead of being dropped by the kernel unseen.
    alignas(cmsghdr) char control[CMSG_SPACE(sizeof(int) * (kMaxFds + 4))];
    msghdr msg = {};
    msg.msg_iov = &iov;
    msg.msg_iovlen = 1;
    msg.msg_control = control;
    msg.msg_controllen = sizeof control;
    ssize_t n;
    do
        n = recvmsg(sock, &msg, MSG_CMSG_CLOEXEC | (wait ? 0 : MSG_DONTWAIT));
    while (n < 0 && errno == EINTR);
    if (n < 0)
        return errno == EAGAIN || errno == EWOULDBLOCK ? Received::Again : Received::Closed;
    const bool fdsOk = collectFds(msg, fds, count);
    if (n == 0 && *count == 0)
        return Received::Closed;
    if (!fdsOk || n != ssize_t(sizeof(Packet)) || (msg.msg_flags & MSG_TRUNC) != 0) {
        for (int i = 0; i < *count; i++)
            close(fds[i]);
        *count = 0;
        return Received::Malformed;
    }
    std::memcpy(p, data, sizeof *p);
    return Received::Packet;
}

namespace {

// Whether /proc/self/fd/<fd> points at something starting with `prefix`.
bool linkStartsWith(int fd, const char *prefix)
{
    char path[64], target[128];
    std::snprintf(path, sizeof path, "/proc/self/fd/%d", fd);
    const ssize_t n = readlink(path, target, sizeof target - 1);
    if (n <= 0)
        return false;
    target[n] = 0;
    return std::strncmp(target, prefix, std::strlen(prefix)) == 0;
}

} // namespace

bool isDmabuf(int fd)
{
    // "/dmabuf:<name>" since Linux 5.x named them; "anon_inode:dmabuf" before.
    return linkStartsWith(fd, "/dmabuf:") || linkStartsWith(fd, "anon_inode:dmabuf");
}

bool isSyncFile(int fd)
{
    return linkStartsWith(fd, "anon_inode:sync_file");
}

bool isSealedMemfd(int fd, uint64_t bytes)
{
    const int seals = fcntl(fd, F_GET_SEALS);
    struct stat st;
    return seals >= 0 && (seals & F_SEAL_SHRINK) != 0 && fstat(fd, &st) == 0 && S_ISREG(st.st_mode)
           && uint64_t(st.st_size) >= bytes;
}

} // namespace wallproto
