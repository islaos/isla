// Play mode: mpv's OpenGL renderer into the dmabuf pool on Isla's render node, a fence with every frame and on every release, the memfd after Fallback.
#include "modes.h"

#include "../core/cap.h"
#include "../core/log.h"
#include "../gl/gpu.h"
#include "../sys/memfd.h"
#include "common.h"

#include <mpv/render_gl.h>
#include <unistd.h>

namespace player {

using namespace wallproto;

namespace {

// Where mpv reads and wakes the loop, and the decoder it was set up for.
struct PlaySetup
{
    int videoFd;
    int wakeFd;
    Decoder decoder;
};

class PlayLoop
{
public:
    PlayLoop(Channel &channel, Media &media, Gpu &gpu, const Probe &probe, PlaySetup setup)
        : m_channel(channel), m_session(channel.session()), m_media(media), m_gpu(gpu), m_probe(probe), m_setup(setup)
    {
    }
    [[noreturn]] void run(bool playAsked);

private:
    void onPacket(Step step, const Packet &p, int fd);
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
    PlaySetup m_setup;
    Cap30 m_cap;
    Slots m_slots;
    int m_fences[kPool] = {-1, -1, -1};
    uint32_t m_next = 0;
    uint64_t m_frames = 0;
    bool m_playAsked = false;
};

void PlayLoop::run(bool playAsked)
{
    m_playAsked = playAsked;
    for (;;) {
        const Woken w = waitFor(m_channel, m_setup.wakeFd, -1);
        Packet p;
        int fd;
        for (Step s; w.socket && (s = m_channel.next(false, &p, &fd)) != Step::None;)
            onPacket(s, p, fd);
        if (!w.media)
            continue;
        m_media.drain();
        checkEnded(m_channel, m_media, m_probe);
        if (m_media.frameWaiting())
            onFrame();
    }
}

void PlayLoop::onPacket(Step step, const Packet &p, int fd)
{
    if (step == Step::Play) {
        m_playAsked = true;
        // Before the preroll frame went out, play once it has.
        if (m_frames > 0)
            m_media.setPaused(false);
    } else if (step == Step::Release && fd >= 0) {
        if (m_session.fallenBack()) {
            close(fd);
        } else {
            if (m_fences[p.index] >= 0)
                close(m_fences[p.index]);
            m_fences[p.index] = fd;
        }
    } else if (step == Step::Fallback) {
        fallBack();
    }
}

void PlayLoop::onFrame()
{
    // Ready says which decoder runs: wait for mpv to report it (it comes
    // with the video's configuration, before or with the first frame).
    if (!m_session.announced() && !m_session.fallenBack()) {
        if (!m_media.state().decoderKnown)
            return;
        if (m_setup.decoder == DecoderGpu && !m_media.state().nvdec) {
            restartOnCpu();
            return;
        }
        announce();
    }
    const bool capped = (m_session.open().flags & kFlagCap30) != 0;
    const int index = capped && m_cap.skip(frameTarget(m_media.render())) ? -1 : pick();
    if (index < 0) {
        skipFrame(m_media.render());
        return;
    }
    render(index);
    if (m_frames++ == 0) {
        logLine("first frame %lld ms after start, %s decoding", static_cast<long long>((nowUs() - startedUs()) / 1000),
                m_media.state().nvdec ? "NVDEC" : "software");
        if ((m_session.open().flags & kFlagPreroll) != 0 && m_playAsked)
            m_media.setPaused(false);
    }
}

// The next buffer Isla does not hold, round robin; -1 when it holds all
// (or the memfd has not gone out yet after Fallback).
int PlayLoop::pick()
{
    for (uint32_t k = 0; k < kPool; k++) {
        const uint32_t i = (m_next + k) % kPool;
        if (m_session.free(i)) {
            m_next = i + 1;
            return int(i);
        }
    }
    return -1;
}

void PlayLoop::render(int index)
{
    const bool memfd = m_session.fallenBack();
    if (!memfd && m_fences[index] >= 0) {
        // Isla's reads of this buffer finish before mpv draws into it.
        m_gpu.waitFence(m_fences[index]);
        m_fences[index] = -1;
    }
    mpv_opengl_fbo fbo = {m_gpu.framebuffer(uint32_t(index)), int(m_session.open().width),
                          int(m_session.open().height), 0};
    int block = 1;
    mpv_render_param params[] = {{MPV_RENDER_PARAM_OPENGL_FBO, &fbo},
                                 {MPV_RENDER_PARAM_BLOCK_FOR_TARGET_TIME, &block},
                                 {MPV_RENDER_PARAM_INVALID, nullptr}};
    mpv_render_context_render(m_media.render(), params);
    Packet f = make(Frame);
    f.index = uint32_t(index);
    f.timeUs = m_media.state().timeUs;
    if (memfd) {
        m_gpu.readPixels(uint32_t(index), m_slots.slot(uint32_t(index)));
        m_channel.send(f);
    } else {
        // Isla takes no dmabuf frame without its render fence.
        const int fence = m_gpu.renderFence();
        if (fence < 0)
            m_channel.fail(ErrorGpuUnavailable, m_probe);
        m_channel.send(f, &fence, 1);
        close(fence);
    }
    m_session.sentFrame(uint32_t(index));
    mpv_render_context_report_swap(m_media.render());
}

void PlayLoop::announce()
{
    const Decoder used = m_media.state().nvdec ? DecoderGpu : DecoderCpu;
    m_channel.send(readyPacket(m_probe, used));
    m_channel.send(m_gpu.buffers(), m_gpu.dmabufs(), int(kPool));
    m_session.sentBuffers(TransportDmabuf, kPool);
}

// The dmabufs did not import: the same frames, read back into a memfd of
// kPool slots, rows top first, R G B A bytes.
void PlayLoop::fallBack()
{
    const Packet &open = m_session.open();
    if (!m_slots.create(kPool, open.width * 4, open.height))
        m_channel.fail(ErrorInternal, m_probe);
    for (int &fence : m_fences) {
        if (fence >= 0)
            close(fence);
        fence = -1;
    }
    Packet b = make(Buffers);
    b.mode = TransportMemfd;
    b.width = open.width;
    b.height = open.height;
    b.index = kPool;
    b.stride = open.width * 4;
    b.fourcc = kAbgr8888;
    const int fd = m_slots.fd();
    m_channel.send(b, &fd, 1);
    m_session.sentBuffers(TransportMemfd, kPool);
    logLine("fell back to a memfd");
    // Isla shows nothing until a memfd frame comes, and a paused preroll
    // would never send one: draw the current picture into slot 0 now (mpv
    // redraws its last frame while paused).
    render(pick());
}

// NVDEC refused the stream and mpv decodes in software with the CUDA
// interop loaded, a CUDA context holding the card in P2. Before Ready, so
// Isla sees one start with decoder Cpu: mpv again, without the interop.
void PlayLoop::restartOnCpu()
{
    logLine("NVDEC refused the stream, decoding on the processor");
    const Packet &open = m_session.open();
    m_media.destroy();
    m_setup.decoder = DecoderCpu;
    if (!m_media.create(m_setup.wakeFd, true, (open.flags & kFlagPreroll) != 0, open.timeUs))
        m_channel.fail(ErrorInternal, m_probe);
    bool played = false;
    m_media.probe(m_channel, m_setup.videoFd, &played);
    m_playAsked = m_playAsked || played;
    if (!m_media.startGl(DecoderCpu, Gpu::procAddress))
        m_channel.fail(ErrorGpuUnavailable, m_probe);
}

} // namespace

void runPlay(Channel &channel, int videoFd)
{
    const Packet open = channel.session().open();
    const int wakeFd = makeWakeFd(channel);
    Media media;
    const bool preroll = (open.flags & kFlagPreroll) != 0;
    if (!media.create(wakeFd, true, preroll, open.timeUs))
        channel.fail(ErrorInternal);
    bool playAsked = false;
    const Probe probe = media.probe(channel, videoFd, &playAsked);
    Gpu gpu;
    if (!gpu.open(open.device) || !gpu.createPool(open.width, open.height))
        channel.fail(ErrorGpuUnavailable, probe);
    // NVDEC's zero copy path is CUDA's interop with NVIDIA's GL: on any
    // other GL (Mesa) the graphics card choice decodes on the processor.
    const Decoder chosen = chooseDecoder(Decoder(open.decoder), probe);
    const Decoder decoder = chosen == DecoderGpu && !gpu.nvidia() ? DecoderCpu : chosen;
    if (!media.startGl(decoder, Gpu::procAddress))
        channel.fail(ErrorGpuUnavailable, probe);
    PlayLoop(channel, media, gpu, probe, {videoFd, wakeFd, decoder}).run(playAsked);
}

} // namespace player
