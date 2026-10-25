// The headless client's frame check: counter stripes (12 bits, one block per bit) and nine colour patches, laid out on a 2560x1440 grid scaled to the frame.
#include "check.h"

#include <cmath>

namespace headless {

namespace {

constexpr double kGridW = 2560, kGridH = 1440;

long counter(const uint8_t *row, uint32_t width)
{
    long v = 0;
    const double block = kGridW / 12;
    for (int b = 0; b < 12; b++) {
        const auto x = uint32_t((b * block + block / 2) / kGridW * width);
        const uint8_t *p = row + 4 * x;
        if ((p[0] + p[1] + p[2]) / 3 > 128)
            v |= 1L << b;
    }
    return v;
}

constexpr double kExpected[9][3] = {{255, 0, 0},     {0, 255, 0},   {0, 0, 255},   {255, 255, 255}, {0, 0, 0},
                                    {255, 255, 0},   {0, 255, 255}, {255, 0, 255}, {128, 128, 128}};

// The worst channel error over the nine patches' centres.
double patchError(const uint8_t *row, uint32_t width)
{
    double worst = 0;
    for (int k = 0; k < 9; k++) {
        const auto x0 = uint32_t((40 + k * 160 + 50) / kGridW * width);
        const auto x1 = uint32_t((40 + k * 160 + 90) / kGridW * width);
        double sum[3] = {0, 0, 0};
        uint32_t n = 0;
        for (uint32_t x = x0; x <= x1; x++, n++)
            for (int c = 0; c < 3; c++)
                sum[c] += row[4 * x + c];
        for (int c = 0; c < 3; c++)
            worst = std::fmax(worst, std::fabs(sum[c] / n - kExpected[k][c]));
    }
    return worst;
}

} // namespace

void FrameCheck::rows(uint32_t height, uint32_t out[4])
{
    out[0] = uint32_t(20 / kGridH * height);
    out[1] = uint32_t(720 / kGridH * height);
    out[2] = uint32_t((kGridH - 20) / kGridH * height);
    out[3] = uint32_t(140 / kGridH * height);
}

void FrameCheck::add(const uint8_t *const rows[4], uint32_t width)
{
    const long a = counter(rows[0], width), b = counter(rows[1], width), c = counter(rows[2], width);
    if (a != b || b != c)
        m_torn++;
    if (m_frames > 0) {
        if (a == m_last)
            m_stale++;
        else if (a < m_last)
            m_wraps++;
        else
            m_gaps += a - m_last - 1;
    }
    m_last = a;
    const double error = patchError(rows[3], width);
    m_worst = std::fmax(m_worst, error);
    // Small outputs blur the patches' edges and the counter's blocks a
    // little; a range or matrix mistake moves them by tens of levels.
    if (error > 16)
        m_badColor++;
    m_frames++;
}

void FrameCheck::print(FILE *f) const
{
    std::fprintf(f, "torn=%ld stale=%ld gaps=%ld wraps=%ld badcolor=%ld worst=%.1f", m_torn, m_stale, m_gaps, m_wraps,
                 m_badColor, m_worst);
}

} // namespace headless
