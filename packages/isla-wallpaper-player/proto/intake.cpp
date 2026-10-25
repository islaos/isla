// Intake: the order and shape rules of what the player sends Isla, per mode, and the frame rate cap.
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
    if (!m_ready || !sizeIs(p, m_width, m_height) || p.index != kPool)
        return Verdict::Malformed;
    if (p.mode == TransportDmabuf) {
        if (m_dmabuf || m_fallback)
            return Verdict::Malformed;
        m_dmabuf = true;
        return Verdict::Accept;
    }
    if (!m_fallback || m_memfd || p.stride != m_width * 4)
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
    const uint32_t stride = (m_width * 4 + 63) / 64 * 64;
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

} // namespace wallproto
