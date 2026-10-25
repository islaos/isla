// The headless client's frame check: the test clips' counter stripes agree and advance, and the colour patches are right (tools/make-clips.sh).
#pragma once

#include <cstdint>
#include <cstdio>

namespace headless {

class FrameCheck
{
public:
    // The rows to read in a frame `height` rows tall, top first: the three
    // counter stripes, then the patch row.
    static void rows(uint32_t height, uint32_t out[4]);
    // One frame from those four rows (4 bytes a pixel, R G B first).
    void add(const uint8_t *const rows[4], uint32_t width);
    void print(FILE *f) const;
    // No torn frame and no wrong colour.
    bool ok() const { return m_frames > 0 && m_torn == 0 && m_badColor == 0; }
    long torn() const { return m_torn; }
    long badColor() const { return m_badColor; }

private:
    long m_frames = 0, m_torn = 0, m_stale = 0, m_gaps = 0, m_wraps = 0, m_badColor = 0;
    long m_last = 0;
    double m_worst = 0;
};

} // namespace headless
