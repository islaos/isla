// The socket to Isla: receiving through the Session, the fd kind checks, sending, and the protocol's exits.
#include "channel.h"

#include "../core/log.h"

#include <cstdio>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

namespace player {

using namespace wallproto;

void quit(int status)
{
    std::fflush(stderr);
    _exit(status);
}

Step Channel::next(bool wait, Packet *p, int *fd)
{
    *fd = -1;
    int fds[kMaxFds];
    int count = 0;
    switch (receive(m_sock, p, fds, &count, wait)) {
    case Received::Again:
        return Step::None;
    case Received::Closed:
        quit(0);
    case Received::Malformed:
        logLine("malformed packet");
        fail(ErrorInternal);
    case Received::Packet:
        break;
    }
    const Step step = take(*p, fds, count, fd);
    if (step == Step::Quit)
        quit(0);
    if (step == Step::Fail) {
        logLine("packet kind %u out of order or malformed", p->kind);
        fail(ErrorInternal);
    }
    return step;
}

namespace {

bool regularFile(int fd)
{
    struct stat st;
    return fstat(fd, &st) == 0 && S_ISREG(st.st_mode);
}

// Watch's sound: a pipe (or FIFO) opened for writing only.
bool writablePipe(int fd)
{
    struct stat st;
    return fstat(fd, &st) == 0 && S_ISFIFO(st.st_mode) && (fcntl(fd, F_GETFL) & O_ACCMODE) == O_WRONLY;
}

} // namespace

// The step, with the fd kind checks the Session cannot do (it never sees
// an fd). Every fd not handed to the caller is closed.
Step Channel::take(const Packet &p, int *fds, int count, int *fd)
{
    Step step = m_session.handle(p, count);
    if (step == Step::Open && regularFile(fds[0]) && (count == 1 || writablePipe(fds[1]))) {
        *fd = fds[0];
        m_audioFd = count == 2 ? fds[1] : -1;
        return step;
    }
    if (step == Step::Release && count == 1 && isSyncFile(fds[0])) {
        *fd = fds[0];
        return step;
    }
    if (step == Step::Open || (step == Step::Release && count == 1))
        step = Step::Fail;
    for (int i = 0; i < count; i++)
        close(fds[i]);
    return step;
}

void Channel::send(const Packet &p, const int *fds, int count)
{
    if (!wallproto::send(m_sock, p, fds, count))
        quit(0);
}

void Channel::fail(uint32_t code, const Probe &probe)
{
    Packet e = make(Error);
    e.code = code;
    e.width = probe.width;
    e.height = probe.height;
    e.fpsMilli = probe.fpsMilli;
    e.timeUs = probe.durationUs;
    wallproto::send(m_sock, e, nullptr, 0);
    quit(1);
}

} // namespace player
