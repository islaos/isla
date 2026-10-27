// The pool loop: mpv's OpenGL renderer into the dmabuf pool on Isla's render node, a fence with every frame and on every release, the memfd after Fallback, Watch's hook.
#include "pool.h"

#include "../core/log.h"

#include <mpv/render_gl.h>
#include <unistd.h>

namespace player {

using namespace wallproto;

void PlayLoop::run(bool playAsked)
{
    m_playAsked = playAsked;
    for (;;) {
        const Woken w = waitFor(m_channel, m_setup.wakeFd, m_hook ? m_hook->timeoutMs() : -1);
        Packet p;
        int fd;
        for (Step s; w.socket && (s = m_channel.next(false, &p, &fd)) != Step::None;)
            onPacket(s, p, fd);
        if (w.media) {
            m_media.drain();
            checkEnded(m_channel, m_media, m_probe);
            if (m_media.frameWaiting())
                onFrame();
        }
        if (m_hook && m_session.readySent())
            m_hook->tick();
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
    } else if (step == Step::Control && m_hook) {
        m_hook->control(p);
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
    const int index = m_setup.cap30 && m_cap.skip(frameTarget(m_media.render())) ? -1 : pick();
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
    mpv_opengl_fbo fbo = {m_gpu.framebuffer(uint32_t(index)), int(m_setup.width), int(m_setup.height), 0};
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
    Packet ready = m_setup.ready;
    ready.decoder = m_media.state().nvdec ? DecoderGpu : DecoderCpu;
    m_channel.send(ready);
    m_session.sentReady();
    m_channel.send(m_gpu.buffers(), m_gpu.dmabufs(), int(kPool));
    m_session.sentBuffers(TransportDmabuf, kPool);
}

// The dmabufs did not import: the same frames, read back into a memfd of
// kPool slots, rows top first, R G B A bytes.
void PlayLoop::fallBack()
{
    if (!m_slots.create(kPool, m_setup.width * 4, m_setup.height))
        m_channel.fail(ErrorInternal, m_probe);
    for (int &fence : m_fences) {
        if (fence >= 0)
            close(fence);
        fence = -1;
    }
    Packet b = make(Buffers);
    b.mode = TransportMemfd;
    b.width = m_setup.width;
    b.height = m_setup.height;
    b.index = kPool;
    b.stride = m_setup.width * 4;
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
    const MediaSetup setup = m_media.setup();
    m_media.destroy();
    m_setup.decoder = DecoderCpu;
    if (!m_media.create(m_setup.wakeFd, setup))
        m_channel.fail(ErrorInternal, m_probe);
    bool played = false;
    m_media.probe(m_channel, m_setup.videoFd, &played);
    m_playAsked = m_playAsked || played;
    if (!m_media.startGl(DecoderCpu, Gpu::procAddress))
        m_channel.fail(ErrorGpuUnavailable, m_probe);
}

} // namespace player
