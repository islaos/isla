// Fuzz target: datagrams of any length carrying 0 to 9 real fds (memfd, eventfd, pipe) through wallproto::receive; the lowest free fd before and after proves nothing leaked.
#include "targets.h"
#include "wallproto.h"

#include <cstring>
#include <fcntl.h>
#include <sys/eventfd.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <unistd.h>

using namespace wallproto;

namespace fuzz {

namespace {

constexpr int kMostFds = 9; // more than receive() keeps (3) and has room for (7)

// A new fd of kind `k`: a memfd, an eventfd, or a pipe's read end.
int makeFd(int k)
{
    if (k == 0)
        return memfd_create("fuzz", MFD_CLOEXEC);
    if (k == 1)
        return eventfd(0, EFD_CLOEXEC);
    int p[2];
    if (pipe2(p, O_CLOEXEC) != 0)
        return -1;
    close(p[1]);
    return p[0];
}

// The lowest fd number free now: any fd leaked takes the lowest one.
int lowestFree()
{
    const int fd = eventfd(0, EFD_CLOEXEC);
    require(fd >= 0);
    close(fd);
    return fd;
}

void sendWithFds(int sock, const uint8_t *bytes, size_t len, const int *fds, int count)
{
    iovec iov = {const_cast<uint8_t *>(bytes), len};
    alignas(cmsghdr) char control[CMSG_SPACE(sizeof(int) * kMostFds)] = {};
    msghdr msg = {};
    msg.msg_iov = &iov;
    msg.msg_iovlen = 1;
    if (count > 0) {
        msg.msg_control = control;
        msg.msg_controllen = CMSG_SPACE(sizeof(int) * count);
        cmsghdr *c = CMSG_FIRSTHDR(&msg);
        c->cmsg_level = SOL_SOCKET;
        c->cmsg_type = SCM_RIGHTS;
        c->cmsg_len = CMSG_LEN(sizeof(int) * count);
        std::memcpy(CMSG_DATA(c), fds, sizeof(int) * count);
    }
    require(sendmsg(sock, &msg, MSG_DONTWAIT) >= 0);
}

// One datagram as `step` (4 bytes: fd count, kinds, length, payload seed).
void oneDatagram(const int sv[2], const uint8_t *step)
{
    const int count = step[0] % (kMostFds + 1);
    int sent[kMostFds];
    for (int i = 0; i < count; i++) {
        sent[i] = makeFd((step[1] >> (i % 4)) % 3);
        require(sent[i] >= 0);
    }
    uint8_t bytes[sizeof(Packet) + 8];
    std::memset(bytes, step[3], sizeof bytes);
    const Packet seed = make(Kind(Frame));
    std::memcpy(bytes, &seed, step[3] & 1 ? sizeof seed : 0);
    const size_t len = step[2] % (sizeof bytes + 1);
    sendWithFds(sv[0], bytes, len, sent, count);
    for (int i = 0; i < count; i++)
        close(sent[i]);
    Packet p;
    int got[kMaxFds], n = -1;
    const Received r = receive(sv[1], &p, got, &n, false);
    require(n >= 0 && n <= int(kMaxFds));
    require(r == Received::Packet || n == 0);
    for (int i = 0; i < n; i++) {
        require((fcntl(got[i], F_GETFD) & FD_CLOEXEC) != 0);
        close(got[i]);
    }
}

} // namespace

void fdPassing(const uint8_t *data, size_t size)
{
    static int sv[2] = {-1, -1};
    if (sv[0] < 0)
        require(socketpair(AF_UNIX, SOCK_SEQPACKET | SOCK_CLOEXEC, 0, sv) == 0);
    const int before = lowestFree();
    for (size_t at = 0; at + 4 <= size && at < 64; at += 4)
        oneDatagram(sv, data + at);
    require(lowestFree() == before);
}

} // namespace fuzz
