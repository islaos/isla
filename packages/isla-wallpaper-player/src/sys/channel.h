// The socket to Isla (fd 3): packets in through the Session's checks, packets out, and the exits the protocol asks for.
#pragma once

#include "../core/policy.h"
#include "../core/session.h"

namespace player {

class Channel
{
public:
    explicit Channel(int sock) : m_sock(sock) {}

    int fd() const { return m_sock; }
    Session &session() { return m_session; }

    // The next packet's step. `wait`: block until one comes, else None
    // when nothing waits. Open: `*fd` is the video (a regular file), and
    // audioFd() Watch's sound pipe when it came. Release: `*fd` is Isla's
    // fence (a sync_file) or -1. The fd is the caller's. Quit and Fail
    // never return: they exit (Fail after Error{ErrorInternal}).
    Step next(bool wait, wallproto::Packet *p, int *fd);
    // Watch with kFlagAudio: Open's 2nd fd, a FIFO's write end, or -1.
    int audioFd() const { return m_audioFd; }

    // Sends or exits 0: a send fails only when Isla is gone.
    void send(const wallproto::Packet &p, const int *fds = nullptr, int count = 0);
    // Error{code} with what the probe found (zeros when it did not run),
    // then exit 1.
    [[noreturn]] void fail(uint32_t code, const Probe &probe = Probe());

private:
    Step take(const wallproto::Packet &p, int *fds, int count, int *fd);

    int m_sock;
    int m_audioFd = -1;
    Session m_session;
};

// Exits at once with `status`, without running destructors (mpv's
// threads may still be running).
[[noreturn]] void quit(int status);

} // namespace player
