// The player's side of the conversation as a pure state machine: which packet from Isla is valid when, and the buffers Isla holds.
#pragma once

#include "wallproto.h"

#include <cstdint>

namespace player {

// What a packet from Isla asks for, once checked against the state.
enum class Step {
    Open,     // the first packet: start the mode it names
    Play,     // Play or Watch mode with Preroll: play on
    Release,  // a buffer or slot is free again (its index in the packet)
    Fallback, // Play or Watch mode: send frames through a memfd from now on
    Control,  // Watch mode, after Ready: pause, resume, seek, speed, loop or the audio delay
    Quit,     // exit now (Quit, or the socket closed)
    Fail,     // malformed or out of order: Error{ErrorInternal}, exit
    None,     // nothing waiting on the socket (Channel only)
};

// No I/O, no mpv, no GPU: the fuzz harness drives it with raw bytes.
class Session
{
public:
    // One packet carrying `fds` fds, after wallproto::receive.
    Step handle(const wallproto::Packet &p, int fds);
    // The player sent Ready (Control is valid from then on).
    void sentReady() { m_readySent = true; }
    // The player sent Buffers: `count` buffers (Play, Watch) or slots (memfd).
    void sentBuffers(wallproto::Transport transport, uint32_t count);
    // The player sent Frame{index}: Isla holds that buffer until it
    // releases it (Play and Watch; Preview, Still and View slots are never
    // released).
    void sentFrame(uint32_t index);
    // Whether buffer `index` may be rendered into (not held by Isla).
    bool free(uint32_t index) const;

    bool opened() const { return m_opened; }
    const wallproto::Packet &open() const { return m_open; }
    bool fallenBack() const { return m_fallback; }
    // Whether Buffers went out (frames may follow).
    bool announced() const { return m_count > 0; }
    bool readySent() const { return m_readySent; }
    // Play and Watch: the dmabuf pool, Release and Fallback.
    bool pooled() const;

private:
    Step openStep(const wallproto::Packet &p);
    Step releaseStep(const wallproto::Packet &p);
    Step fallbackStep();

    wallproto::Packet m_open = {};
    bool m_opened = false;
    bool m_played = false;
    bool m_readySent = false;
    bool m_fallback = false;
    wallproto::Transport m_transport = wallproto::TransportDmabuf;
    uint32_t m_count = 0; // buffers announced, 0 before Buffers
    uint32_t m_held = 0;  // bit i: Isla holds buffer i
};

} // namespace player
