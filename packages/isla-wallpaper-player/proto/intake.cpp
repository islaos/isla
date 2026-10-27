// Intake: the order and shape rules of what the player sends Isla, per mode, the frame rate cap and Watch's position cap.
#include "intake.h"

namespace wallproto {

namespace {

constexpr int64_t kSecondNs = 1000000000;
// Frames a second over twice the rate: a few for timing jitter and the
// frame a Fallback draws again.
constexpr uint32_t kSlack = 4;

bool sizeIs(const Packet &p, uint32_t width, uint32_t height)
{
    return p.width == width && p.height == height;
}

bool sizeWithin(const Packet &p, uint32_t width, uint32_t height)
{
    return p.width <= width && p.height <= height;
}

} // namespace

bool RateLimit::allow(int64_t nowNs)
{
    if (nowNs - m_windowStart >= kSecondNs || nowNs < m_windowStart) {
        m_windowStart = nowNs;
        m_inWindow = 0;
    }
    const uint32_t fps = m_fpsMilli > 0 ? (m_fpsMilli + 999) / 1000 : 30;
    return ++m_inWindow <= fps * 2 + kSlack;
}

Verdict PlayIntake::ready(const Packet &p)
{
    if (m_ready || m_dmabuf)
        return Verdict::Malformed;
    m_ready = true;
    m_rate.setFpsMilli(p.fpsMilli);
    return Verdict::Accept;
}

Verdict PlayIntake::buffers(const Packet &p)
{
    if (!m_ready || p.index != kPool)
        return Verdict::Malformed;
    if (p.mode == TransportDmabuf) {
        const bool sized = m_within ? sizeWithin(p, m_width, m_height) : sizeIs(p, m_width, m_height);
        if (m_dmabuf || m_fallback || !sized)
            return Verdict::Malformed;
        m_dmabuf = true;
        m_bufferWidth = p.width;
        m_bufferHeight = p.height;
        return Verdict::Accept;
    }
    // The memfd only after Fallback, which only follows the dmabufs, so
    // their size is known.
    if (!m_fallback || !m_dmabuf || m_memfd || !sizeIs(p, m_bufferWidth, m_bufferHeight)
        || p.stride != m_bufferWidth * 4)
        return Verdict::Malformed;
    m_memfd = true;
    return Verdict::Accept;
}

Verdict PlayIntake::frame(const Packet &p, bool fenced, int64_t nowNs)
{
    if (!m_dmabuf || p.index >= kPool || !m_rate.allow(nowNs))
        return Verdict::Malformed;
    if (m_memfd)
        return fenced ? Verdict::Malformed : Verdict::Accept;
    if (!fenced)
        return Verdict::Malformed;
    return m_fallback ? Verdict::Drop : Verdict::Accept;
}

Verdict WatchIntake::ready(const Packet &p)
{
    const Verdict v = PlayIntake::ready(p);
    if (v == Verdict::Accept) {
        m_ready = true;
        m_durationUs = p.timeUs;
    }
    return v;
}

// A sliding second: the oldest of the last kMaxPositions accepted must be
// a second old or more.
Verdict WatchIntake::position(const Packet &p, int64_t nowNs)
{
    if (!m_ready || (m_durationUs > 0 && p.timeUs > m_durationUs + 1000000))
        return Verdict::Malformed;
    int64_t &oldest = m_positions[m_positionCount % kMaxPositions];
    if (m_positionCount >= kMaxPositions && nowNs - oldest < kSecondNs)
        return Verdict::Malformed;
    oldest = nowNs;
    m_positionCount++;
    return Verdict::Accept;
}

Verdict SoftIntake::ready(const Packet &p)
{
    if (m_ready || m_count != 0)
        return Verdict::Malformed;
    m_ready = true;
    m_rate.setFpsMilli(p.fpsMilli < 30000 ? p.fpsMilli : 30000);
    return Verdict::Accept;
}

Verdict SoftIntake::buffers(const Packet &p)
{
    const uint32_t stride = softStride(m_width);
    const bool countOk = m_exact ? p.index == m_maxSlots : p.index >= 1 && p.index <= m_maxSlots;
    if (!m_ready || m_count != 0 || p.mode != TransportMemfd || !sizeIs(p, m_width, m_height) || !countOk
        || p.stride != stride)
        return Verdict::Malformed;
    m_count = p.index;
    return Verdict::Accept;
}

Verdict SoftIntake::frame(const Packet &p, bool fenced, int64_t nowNs)
{
    if (m_count == 0 || fenced || p.index >= m_count || !m_rate.allow(nowNs))
        return Verdict::Malformed;
    return Verdict::Accept;
}

Verdict ViewIntake::ready(const Packet &p)
{
    if (m_stage != Stage::Open || (p.flags & kReadyImage) == 0)
        return Verdict::Malformed;
    m_stage = Stage::Ready;
    return Verdict::Accept;
}

Verdict ViewIntake::buffers(const Packet &p)
{
    if (m_stage != Stage::Ready || p.mode != TransportMemfd || p.index != 1 || !sizeWithin(p, m_width, m_height)
        || uint64_t(p.width) * p.height > kMaxViewPixels || p.stride != softStride(p.width))
        return Verdict::Malformed;
    m_stage = Stage::Buffers;
    return Verdict::Accept;
}

Verdict ViewIntake::frame(const Packet &p, bool fenced, int64_t)
{
    if (m_stage != Stage::Buffers || fenced || p.index != 0)
        return Verdict::Malformed;
    m_stage = Stage::Done;
    return Verdict::Accept;
}

Verdict ExportIntake::ready(const Packet &p)
{
    if (m_stage != Stage::Open || (p.flags & kReadyImage) == 0)
        return Verdict::Malformed;
    m_width = p.width;
    m_height = p.height;
    m_stage = Stage::Ready;
    return Verdict::Accept;
}

Verdict ExportIntake::buffers(const Packet &p)
{
    if (m_stage != Stage::Ready || p.mode != TransportMemfd || p.index != 1 || !sizeIs(p, m_width, m_height)
        || p.fourcc != kAbgr8888 || p.stride != softStride(p.width))
        return Verdict::Malformed;
    m_stage = Stage::Buffers;
    return Verdict::Accept;
}

Verdict ExportIntake::frame(const Packet &p, bool fenced, int64_t)
{
    if (m_stage != Stage::Buffers || fenced || p.index != 0)
        return Verdict::Malformed;
    m_stage = Stage::Done;
    return Verdict::Accept;
}

} // namespace wallproto
