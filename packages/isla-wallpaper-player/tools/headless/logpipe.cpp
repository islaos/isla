// The player's stderr read as Isla reads it: bounded per wakeup, 20 lines kept, then the pipe closed (the player's writes then fail with EPIPE).
#include "logpipe.h"

#include <cstdio>
#include <unistd.h>

namespace headless {

namespace {

constexpr int kMaxLines = 20;
constexpr size_t kMaxLineChars = 240;
constexpr long kMaxReadPerWakeup = 16 * 1024;

} // namespace

LogPipe::~LogPipe()
{
    close();
}

void LogPipe::read()
{
    char buffer[4096];
    for (long taken = 0; m_fd >= 0 && taken < kMaxReadPerWakeup;) {
        const ssize_t n = ::read(m_fd, buffer, sizeof buffer);
        if (n <= 0) {
            if (n == 0)
                close();
            return;
        }
        taken += n;
        m_bytes += n;
        for (ssize_t i = 0; i < n && m_fd >= 0; i++) {
            if (buffer[i] == '\n')
                onLine();
            else if (m_line.size() < kMaxLineChars)
                m_line += buffer[i];
        }
    }
}

void LogPipe::onLine()
{
    std::fprintf(stderr, "%s\n", m_line.c_str());
    m_line.clear();
    if (++m_lines >= kMaxLines) {
        m_closedEarly = true;
        close();
    }
}

void LogPipe::close()
{
    if (m_fd >= 0)
        ::close(m_fd);
    m_fd = -1;
}

} // namespace headless
