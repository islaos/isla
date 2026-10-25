// isla-wallpaper-flood: a hostile player for tests; a legit pool after Isla's Open, then valid Frames as fast as the socket takes them (-frames) or stderr flooded beside legit frames at 30 a second (-log).
#include "../../src/gl/gpu.h"
#include "../../src/sys/memfd.h"
#include "wallproto.h"

#include <cerrno>
#include <csignal>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <poll.h>
#include <unistd.h>

using namespace wallproto;

namespace {

constexpr int kSock = 3;

// The pool's Buffers packet and fds, and whether frames carry a fence.
struct Pool
{
    player::Gpu gpu;
    player::Slots slots;
    Packet buffers = {};
    const int *fds = nullptr;
    int count = 0;
    int fence = -1; // Play: one sync_file, already signalled, sent with every frame
};

[[noreturn]] void quit(int status)
{
    _exit(status);
}

// Takes whatever Isla sent: Release fences closed, Quit or a hang-up exits.
// Returns how many Releases came.
uint32_t drain()
{
    for (uint32_t releases = 0;;) {
        Packet p;
        int fds[kMaxFds], count = 0;
        const Received r = receive(kSock, &p, fds, &count, false);
        for (int i = 0; i < count; i++)
            close(fds[i]);
        if (r == Received::Again)
            return releases;
        if (r == Received::Closed || (r == Received::Packet && p.kind == Quit))
            quit(0);
        releases += r == Received::Packet && p.kind == Release ? 1 : 0;
    }
}

// Play: the player's own GL pool on Isla's render node, and one render
// fence waited until signalled.
bool playPool(const Packet &open, Pool &pool)
{
    if (!pool.gpu.open(open.device) || !pool.gpu.createPool(open.width, open.height))
        return false;
    pool.buffers = pool.gpu.buffers();
    pool.fds = pool.gpu.dmabufs();
    pool.count = int(kPool);
    pool.fence = pool.gpu.renderFence();
    pollfd p = {pool.fence, POLLIN, 0};
    return pool.fence >= 0 && poll(&p, 1, 2000) == 1;
}

// Preview and Still: a sealed memfd as the player makes it.
bool softPool(const Packet &open, Pool &pool)
{
    const uint32_t count = open.mode == ModeStill ? 1 : kMaxSlots;
    const uint32_t stride = (open.width * 4 + 63) / 64 * 64;
    if (!pool.slots.create(count, stride, open.height))
        return false;
    Packet &b = pool.buffers;
    b = make(Buffers);
    b.mode = TransportMemfd;
    b.width = open.width;
    b.height = open.height;
    b.index = count;
    b.stride = stride;
    b.fourcc = kXbgr8888;
    static int fd;
    fd = pool.slots.fd();
    pool.fds = &fd;
    pool.count = 1;
    return true;
}

void announce(const Packet &open, const Pool &pool)
{
    Packet r = make(Ready);
    r.width = open.width;
    r.height = open.height;
    r.code = CodecH264;
    r.decoder = open.mode == ModePlay ? DecoderGpu : DecoderCpu;
    r.fpsMilli = 30000;
    if (!send(kSock, r, nullptr, 0) || !send(kSock, pool.buffers, pool.fds, pool.count))
        quit(0);
}

void sendFrame(const Pool &pool, uint32_t index)
{
    Packet f = make(Frame);
    f.index = index % pool.buffers.index;
    if (!send(kSock, f, &pool.fence, pool.fence >= 0 ? 1 : 0))
        quit(0);
}

int64_t nowNs()
{
    timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return int64_t(t.tv_sec) * 1000000000 + t.tv_nsec;
}

// Frames at 30 a second, as a legit player sends them (in Play, only
// while Isla holds fewer than kPool buffers; never a catch-up burst);
// between them, stderr as fast as it goes (until Isla closes the pipe:
// SIGPIPE is ignored, the writes just fail).
[[noreturn]] void floodLog(const Pool &pool, bool play)
{
    char line[128];
    std::memset(line, 'x', sizeof line);
    line[sizeof line - 1] = '\n';
    bool open = true;
    uint32_t sent = 0, released = 0;
    for (int64_t due = nowNs();; due = nowNs() + 33333333) {
        while (nowNs() < due) {
            released += drain();
            if (open && write(2, line, sizeof line) < 0 && errno == EPIPE)
                open = false;
            if (!open)
                usleep(1000);
        }
        if (!play || sent - released < kPool)
            sendFrame(pool, sent++);
    }
}

} // namespace

int main(int argc, char **argv)
{
    std::signal(SIGPIPE, SIG_IGN);
    const bool log = argc > 0 && std::strstr(argv[0], "-log") != nullptr;
    Packet open;
    int fds[kMaxFds], count = 0;
    if (receive(kSock, &open, fds, &count, true) != Received::Packet || !checkForPlayer(open, count)
        || open.kind != Open)
        quit(1);
    Pool pool;
    if (!(open.mode == ModePlay ? playPool(open, pool) : softPool(open, pool)))
        quit(1);
    announce(open, pool);
    if (log)
        floodLog(pool, open.mode == ModePlay);
    for (uint32_t i = 0;; i++) {
        if (i % 64 == 0)
            drain();
        sendFrame(pool, i);
    }
}
