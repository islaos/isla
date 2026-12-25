// The headless client's conversation: Open, every packet checked as Isla checks it (checkForIsla, then the mode's intake), buffers imported or mapped, frames read back and released with fences, stderr read as Isla reads it.
#include "client.h"

#include <cerrno>
#include <ctime>
#include <fcntl.h>
#include <poll.h>
#include <sys/mman.h>
#include <unistd.h>

namespace headless {

using namespace wallproto;

namespace {

void closeAll(int *fds, int count)
{
    for (int i = 0; i < count; i++)
        close(fds[i]);
}

// Packets handled per wakeup, as Isla bounds its GUI thread's work.
constexpr int kPacketsPerWakeup = 16;

// Ready, Buffers or Frame through one intake.
template <typename Intake>
Verdict route(Intake &in, const Packet &p, bool fenced, int64_t nowNs)
{
    if (p.kind == Ready)
        return in.ready(p);
    if (p.kind == Buffers)
        return in.buffers(p);
    return in.frame(p, fenced, nowNs);
}

} // namespace

double now()
{
    timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return double(t.tv_sec) + double(t.tv_nsec) / 1e9;
}

Client::Client(const Options &options)
    : m_o(options), m_play(options.width, options.height),
      m_soft(options.width, options.height, options.mode == ModeStill ? 1 : kMaxSlots, options.mode == ModeStill),
      m_view(options.width, options.height), m_watch(options.width, options.height)
{
    parseScript();
}

Result Client::run()
{
    Result r;
    const int video = open(m_o.video.c_str(), O_RDONLY | O_CLOEXEC);
    if (video < 0) {
        r.error = "cannot open the video";
        return r;
    }
    m_sock = spawn();
    Packet o = make(Open);
    o.mode = m_o.mode;
    o.decoder = m_o.decoder;
    // Export has no box: the source's own size.
    o.width = m_o.mode == ModeExport ? 0 : m_o.width;
    o.height = m_o.mode == ModeExport ? 0 : m_o.height;
    o.flags = m_o.flags;
    o.device = pooled() ? m_o.device : 0;
    int fds[2] = {video, (m_o.flags & kFlagAudio) != 0 ? openAudio() : -1};
    send(m_sock, o, fds, fds[1] >= 0 ? 2 : 1);
    closeAll(fds, fds[1] >= 0 ? 2 : 1);
    converse(r);
    finish(r);
    return r;
}

// Packets until the time is up, a hang, an Error, a broken rule or the
// player's exit; Watch's script runs on the way, its sound is read.
bool Client::converse(Result &r)
{
    const double start = now();
    double first = 0, last = 0;
    for (bool going = true; going;) {
        const double t = now();
        const double deadline = r.frames == 0 ? start + m_o.timeout : first + m_o.seconds;
        if (t >= deadline) {
            if (r.frames == 0)
                r.error = "no frame";
            break;
        }
        if (r.frames > 0)
            runScript(t - first);
        const double wake = r.frames > 0 && first + nextScript() < deadline ? first + nextScript() : deadline;
        pollfd p[3] = {{m_sock, POLLIN, 0}, {m_log.fd(), POLLIN, 0}, {m_audio, POLLIN, 0}};
        if (poll(p, 3, int((wake - t) * 1000) + 1) <= 0)
            continue;
        if (p[1].revents != 0)
            m_log.read();
        if (p[2].revents != 0)
            readAudio(r);
        for (int k = 0; going && p[0].revents != 0 && k < kPacketsPerWakeup; k++) {
            Packet packet;
            int fds[kMaxFds], count = 0;
            const Received got = receive(m_sock, &packet, fds, &count, false);
            if (got == Received::Again)
                break;
            if (got != Received::Packet) {
                const bool once = m_o.mode == ModeStill || m_o.mode == ModeView || m_o.mode == ModeExport;
                if (got == Received::Malformed || !(once && r.frames == 1))
                    r.error = got == Received::Malformed ? "malformed datagram" : "player closed the socket";
                going = false;
                break;
            }
            const long before = r.frames;
            going = onPacket(packet, fds, count, r);
            if (r.frames > before) {
                last = now();
                first = before == 0 ? last : first;
                r.firstFrameMs = before == 0 ? (first - start) * 1000 : r.firstFrameMs;
            }
        }
    }
    r.fps = r.frames > 1 && last > first ? double(r.frames - 1) / (last - first) : 0;
    return r.error.empty();
}

// The mode's intake verdict for a checked packet (Error is always taken;
// Position only in Watch).
Verdict Client::intake(const Packet &p, int count)
{
    const auto nowNs = int64_t(now() * 1e9);
    const bool fenced = count == 1;
    if (p.kind == Error)
        return Verdict::Accept;
    if (p.kind == Position)
        return m_o.mode == ModeWatch ? m_watch.position(p, nowNs) : Verdict::Malformed;
    switch (m_o.mode) {
    case ModePlay:
        return route(m_play, p, fenced, nowNs);
    case ModeWatch:
        return route(m_watch, p, fenced, nowNs);
    case ModeView:
        return route(m_view, p, fenced, nowNs);
    case ModeExport:
        return route(m_export, p, fenced, nowNs);
    default:
        return route(m_soft, p, fenced, nowNs);
    }
}

bool Client::onPacket(const Packet &p, int *fds, int count, Result &r)
{
    if (!checkForIsla(p, count)) {
        closeAll(fds, count);
        r.error = "packet failed checkForIsla";
        return false;
    }
    const Verdict v = intake(p, count);
    if (v != Verdict::Accept) {
        closeAll(fds, count);
        if (v == Verdict::Malformed)
            r.error = "intake refused packet kind " + std::to_string(p.kind);
        return v == Verdict::Drop;
    }
    switch (p.kind) {
    case Ready:
        r.readyDecoder = p.decoder;
        r.readyWidth = p.width, r.readyHeight = p.height, r.readyFlags = p.flags;
        return true;
    case Buffers:
        return onBuffers(p, fds, count, r);
    case Frame:
        return onFrame(p, fds, count, r);
    case Position:
        onPosition(p, r);
        return true;
    default: // Error
        r.playerError = p.code;
        r.error = "player sent Error";
        return false;
    }
}

bool Client::onBuffers(const Packet &p, int *fds, int count, Result &r)
{
    r.transport = p.mode;
    r.bufferWidth = p.width, r.bufferHeight = p.height;
    if (p.mode == TransportMemfd) {
        const uint64_t bytes = uint64_t(p.index) * p.stride * p.height;
        // View's and Export's frame is drawn before it is sent: sealed
        // against writes.
        const bool drawn = m_o.mode == ModeView || m_o.mode == ModeExport;
        const bool sealed = drawn ? isFrozenMemfd(fds[0], bytes) : isSealedMemfd(fds[0], bytes);
        void *map = sealed ? mmap(nullptr, bytes, PROT_READ, MAP_SHARED, fds[0], 0) : MAP_FAILED;
        close(fds[0]);
        if (map == MAP_FAILED) {
            r.error = "memfd not sealed, too small or not mappable";
            return false;
        }
        m_map = static_cast<uint8_t *>(map);
        m_mapBytes = bytes;
    } else {
        for (int i = 0; i < count; i++)
            if (!isDmabuf(fds[i]))
                r.error = "Buffers fd is not a dmabuf";
        bool imported = false, fdsTaken = false;
        if (r.error.empty() && !m_o.fallback) {
            m_gpuOpen = m_gpuOpen || m_importer.open(m_o.device);
            fdsTaken = m_gpuOpen;
            imported = m_gpuOpen && m_importer.import(p, fds);
        }
        if (!fdsTaken)
            closeAll(fds, count);
        if (!r.error.empty())
            return false;
        if (!imported) {
            // As Isla does: no import, the same frames through a memfd.
            send(m_sock, make(Fallback), nullptr, 0);
            m_play.fallbackSent();
            m_watch.fallbackSent();
            m_held = -1;
            return true;
        }
    }
    m_buffers = p;
    m_haveBuffers = true;
    m_rows.assign(size_t(p.width) * 4 * 4, 0);
    return true;
}

bool Client::onFrame(const Packet &p, int *fds, int count, Result &r)
{
    if (!m_haveBuffers) { // frames sent before our Fallback arrived
        closeAll(fds, count);
        return true;
    }
    const bool dmabuf = m_buffers.mode == TransportDmabuf;
    if (p.index >= m_buffers.index || (count == 1 && !isSyncFile(fds[0])) || (count == 1 && !dmabuf)) {
        closeAll(fds, count);
        r.error = "Frame index or fence wrong";
        return false;
    }
    if (count == 1)
        m_importer.wait(fds[0]);
    if (m_o.check) {
        uint32_t rows[4];
        FrameCheck::rows(m_buffers.height, rows);
        const uint8_t *rp[4];
        if (dmabuf)
            m_importer.readRows(p.index, rows, m_rows.data());
        for (int k = 0; k < 4; k++)
            rp[k] = dmabuf ? m_rows.data() + size_t(k) * m_buffers.width * 4
                           : m_map + (size_t(p.index) * m_buffers.height + rows[k]) * m_buffers.stride;
        m_check.add(rp, m_buffers.width);
    }
    if (m_o.mode == ModeView || m_o.mode == ModeExport)
        dump(p);
    // Hold this one until the next, like a compositor; release the last.
    if (pooled() && m_held >= 0) {
        Packet rel = make(Release);
        rel.index = uint32_t(m_held);
        const int fence = dmabuf ? m_importer.fence() : -1;
        send(m_sock, rel, &fence, fence >= 0 ? 1 : 0);
        if (fence >= 0)
            close(fence);
    }
    m_held = int(p.index);
    r.frames++;
    if ((m_o.flags & kFlagPreroll) != 0 && !m_played) {
        send(m_sock, make(Play), nullptr, 0);
        m_played = true;
    }
    return true;
}

} // namespace headless
