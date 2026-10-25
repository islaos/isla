// The headless client's GPU side: its own EGL context on the same render node, the player's dmabufs imported, fences waited on and made.
#pragma once

#include "wallproto.h"

#include <cstdint>

namespace headless {

class Importer
{
public:
    bool open(uint32_t minor);
    // Imports the pool; takes the fds. False when any buffer fails (the
    // client then sends Fallback).
    bool import(const wallproto::Packet &buffers, const int *fds);
    // A GPU wait on the player's render fence; takes `fd`.
    void wait(int fd);
    // Rows `rows[0..4)` of buffer `index` into `out` (4 * width bytes each).
    void readRows(uint32_t index, const uint32_t rows[4], uint8_t *out);
    // A sync_file for this context's reads so far, or -1.
    int fence();

private:
    void *m_display = nullptr;
    uint32_t m_width = 0;
    unsigned m_fbos[wallproto::kPool] = {};
};

} // namespace headless
