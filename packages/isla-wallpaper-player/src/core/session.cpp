// The player's side of the conversation: each packet from Isla checked against what came before, and the buffers Isla holds.
#include "session.h"

namespace player {

using namespace wallproto;

Step Session::handle(const Packet &p, int fds)
{
    if (!checkForPlayer(p, fds))
        return Step::Fail;
    if (p.kind == Quit)
        return Step::Quit;
    if (!m_opened)
        return p.kind == Open ? openStep(p) : Step::Fail;
    switch (p.kind) {
    case Play:
        if (!pooled() || (m_open.flags & kFlagPreroll) == 0 || m_played)
            return Step::Fail;
        m_played = true;
        return Step::Play;
    case Release:
        return releaseStep(p);
    case Fallback:
        return fallbackStep();
    case Control:
        return m_open.mode == ModeWatch && m_readySent ? Step::Control : Step::Fail;
    default: // a second Open
        return Step::Fail;
    }
}

bool Session::pooled() const
{
    return m_open.mode == ModePlay || m_open.mode == ModeWatch;
}

Step Session::openStep(const Packet &p)
{
    m_open = p;
    m_opened = true;
    return Step::Open;
}

// Only a buffer Isla holds, in Play or Watch mode, after Buffers.
Step Session::releaseStep(const Packet &p)
{
    if (!pooled() || p.index >= m_count || (m_held & (1u << p.index)) == 0)
        return Step::Fail;
    m_held &= ~(1u << p.index);
    return Step::Release;
}

// Once, in Play or Watch mode, after the dmabufs went out. Every hold
// ends: Isla never imported them, and releases nothing sent before the
// memfd's Buffers.
Step Session::fallbackStep()
{
    if (!pooled() || m_count == 0 || m_transport != TransportDmabuf || m_fallback)
        return Step::Fail;
    m_fallback = true;
    m_count = 0;
    m_held = 0;
    return Step::Fallback;
}

void Session::sentBuffers(Transport transport, uint32_t count)
{
    m_transport = transport;
    m_count = count;
    m_held = 0;
}

void Session::sentFrame(uint32_t index)
{
    if (pooled() && index < m_count && index < 32)
        m_held |= 1u << index;
}

bool Session::free(uint32_t index) const
{
    return index < m_count && index < 32 && (m_held & (1u << index)) == 0;
}

} // namespace player
