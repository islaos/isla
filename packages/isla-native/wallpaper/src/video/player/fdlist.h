// FdList, the fds a packet carried, closed unless taken; and Channel, the player's socket shared by the GUI and render threads.
#pragma once

#include <memory>
#include <mutex>
#include <unistd.h>

#include "wallproto.h"

// Up to wallproto::kMaxFds fds; whatever is not take()n is closed with it.
class FdList
{
public:
    FdList() = default;
    FdList(const FdList &) = delete;
    FdList &operator=(const FdList &) = delete;
    FdList(FdList &&other) noexcept { *this = std::move(other); }
    FdList &operator=(FdList &&other) noexcept
    {
        if (this != &other) {
            reset();
            m_count = other.m_count;
            for (int i = 0; i < m_count; i++)
                m_fds[i] = other.m_fds[i];
            other.m_count = 0;
        }
        return *this;
    }
    ~FdList() { reset(); }

    int *data() { return m_fds; }
    int *countPtr() { return &m_count; }
    int count() const { return m_count; }
    int at(int i) const { return i < m_count ? m_fds[i] : -1; }
    // The fd at `i`, now the caller's (-1 when absent or taken).
    int take(int i)
    {
        if (i >= m_count)
            return -1;
        const int fd = m_fds[i];
        m_fds[i] = -1;
        return fd;
    }

private:
    void reset()
    {
        for (int i = 0; i < m_count; i++)
            if (m_fds[i] >= 0)
                close(m_fds[i]);
        m_count = 0;
    }

    int m_fds[wallproto::kMaxFds] = {-1, -1, -1};
    int m_count = 0;
};

// The socket to one player. The GUI thread reads and sends; the render
// thread sends Release. close() (GUI thread) makes every later send a
// no-op, so a buffer set outliving its player releases into nothing.
class Channel
{
public:
    explicit Channel(int fd) : m_fd(fd) {}
    ~Channel() { close(); }

    int fd() const { return m_fd; }
    // Sends `p` with `fds` (not taken: still the caller's to close).
    bool send(const wallproto::Packet &p, const int *fds = nullptr, int count = 0)
    {
        std::lock_guard<std::mutex> lock(m_lock);
        return m_fd >= 0 && wallproto::send(m_fd, p, fds, count);
    }
    void close()
    {
        std::lock_guard<std::mutex> lock(m_lock);
        if (m_fd >= 0)
            ::close(m_fd);
        m_fd = -1;
    }

private:
    std::mutex m_lock;
    int m_fd;
};

using ChannelPtr = std::shared_ptr<Channel>;
