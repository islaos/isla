// The player's stderr read as Isla reads it: a pipe, the first 20 lines forwarded (240 characters each), then closed; at most 16 KiB read per wakeup.
#pragma once

#include <string>

namespace headless {

class LogPipe
{
public:
    ~LogPipe();
    void take(int fd) { m_fd = fd; }
    int fd() const { return m_fd; }
    // One wakeup's read; closes the pipe after the last line kept or at EOF.
    void read();
    int lines() const { return m_lines; }
    long bytes() const { return m_bytes; }
    bool closedEarly() const { return m_closedEarly; }

private:
    void onLine();
    void close();

    int m_fd = -1;
    int m_lines = 0;
    long m_bytes = 0;
    bool m_closedEarly = false;
    std::string m_line;
};

} // namespace headless
