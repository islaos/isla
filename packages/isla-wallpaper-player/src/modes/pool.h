// The dmabuf pool's loop Play and Watch share: mpv's OpenGL frames into three fenced buffers, releases, the memfd after Fallback, and a hook for Watch's controls and positions.
#pragma once

#include "../core/cap.h"
#include "../gl/gpu.h"
#include "../sys/memfd.h"
#include "common.h"

namespace player {

// Where mpv reads and wakes the loop, the decoder it was set up for, the
// buffers' size and what Ready says.
struct PoolSetup
{
    int videoFd;
    int wakeFd;
    wallproto::Decoder decoder;
    uint32_t width; // the buffers (Play: the output; Watch: the fit inside the box)
    uint32_t height;
    bool cap30;              // skip frames due less than 29 ms after the last
    wallproto::Packet ready; // Ready, but the decoder (known with the first frame)
};

// What Watch adds: Isla's controls in, positions out. Called on the loop's
// thread; never blocks.
class PoolHook
{
public:
    virtual ~PoolHook() = default;
    // A checked Control (Watch, after Ready).
    virtual void control(const wallproto::Packet &p) = 0;
    // After every wakeup once Ready went out (mpv's events drained).
    virtual void tick() = 0;
    // How long the loop may sleep before tick() needs to run (-1: until
    // something wakes it).
    virtual int timeoutMs() const = 0;
};

class PlayLoop
{
public:
    PlayLoop(Channel &channel, Media &media, Gpu &gpu, const Probe &probe, PoolSetup setup, PoolHook *hook)
        : m_channel(channel), m_session(channel.session()), m_media(media), m_gpu(gpu), m_probe(probe), m_setup(setup),
          m_hook(hook)
    {
    }
    [[noreturn]] void run(bool playAsked);

private:
    void onPacket(Step step, const wallproto::Packet &p, int fd);
    void onFrame();
    int pick();
    void render(int index);
    void announce();
    void fallBack();
    void restartOnCpu();

    Channel &m_channel;
    Session &m_session;
    Media &m_media;
    Gpu &m_gpu;
    const Probe &m_probe;
    PoolSetup m_setup;
    PoolHook *m_hook;
    Cap30 m_cap;
    Slots m_slots;
    int m_fences[wallproto::kPool] = {-1, -1, -1};
    uint32_t m_next = 0;
    uint64_t m_frames = 0;
    bool m_playAsked = false;
};

} // namespace player
