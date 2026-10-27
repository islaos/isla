// The headless client's View, Export and Watch side: the PCM pipe and its byte rate, the timed control script (with mute, the pipe closed as Isla does when no sound output starts), the positions, and the picture dumped as a PPM (View) or a PAM with alpha (Export).
#include "client.h"

#include <algorithm>
#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <fcntl.h>
#include <sstream>
#include <unistd.h>

namespace headless {

using namespace wallproto;

namespace {

// The pipe Isla gives the player for sound: small, so latency stays bounded.
constexpr int kPipeBytes = 16384;

struct Word
{
    const char *name;
    uint32_t code;
};
// "mute" sends nothing: the client closes the PCM pipe's read end.
constexpr uint32_t kMute = 0;
constexpr Word kWords[] = {{"pause", ControlPause}, {"resume", ControlResume},     {"seek", ControlSeek},
                           {"speed", ControlSpeed}, {"loop", ControlLoop},         {"delay", ControlAudioDelay},
                           {"mute", kMute}};

// "SECONDS:WORD[=VALUE]" as a Control: seek in ms, delay in us, speed in
// permille, loop 0 or 1.
bool parseStep(const std::string &item, double *at, Packet *p)
{
    const size_t colon = item.find(':');
    if (colon == std::string::npos)
        return false;
    *at = std::atof(item.substr(0, colon).c_str());
    const std::string rest = item.substr(colon + 1);
    const size_t eq = rest.find('=');
    const std::string word = rest.substr(0, eq);
    const long long value = eq == std::string::npos ? 0 : std::atoll(rest.c_str() + eq + 1);
    *p = make(wallproto::Control);
    for (const Word &w : kWords) {
        if (word != w.name)
            continue;
        p->code = w.code;
        if (w.code == ControlSeek)
            p->timeUs = value * 1000;
        else if (w.code == ControlAudioDelay)
            p->timeUs = value;
        else
            p->index = uint32_t(value);
        return true;
    }
    return false;
}

} // namespace

bool Client::pooled() const
{
    return m_o.mode == ModePlay || m_o.mode == ModeWatch;
}

// The PCM pipe: the write end goes to the player with Open, the read end
// stays here, non-blocking.
int Client::openAudio()
{
    int fds[2];
    if (pipe2(fds, O_CLOEXEC) != 0)
        std::exit(2);
    fcntl(fds[0], F_SETPIPE_SZ, kPipeBytes);
    fcntl(fds[0], F_SETFL, O_NONBLOCK);
    m_audio = fds[0];
    return fds[1];
}

void Client::readAudio(Result &r)
{
    uint8_t buffer[65536];
    const ssize_t got = read(m_audio, buffer, sizeof buffer);
    if (got == 0 || (got < 0 && errno != EAGAIN)) {
        close(m_audio);
        m_audio = -1;
        return;
    }
    if (got < 0)
        return;
    const double t = now();
    m_audioFirst = r.audioBytes == 0 ? t : m_audioFirst;
    // The rate leaves out the first 2 s: mpv fills its own buffer ahead
    // first (1.4 s of sound at once when the reader keeps up).
    if (m_audioMark == 0 && t - m_audioFirst >= 2.0) {
        m_audioMark = t;
        m_audioMarkBytes = r.audioBytes;
    }
    m_audioLast = t;
    r.audioBytes += got;
    r.audioRate = m_audioLast > m_audioMark && m_audioMark > 0
                      ? double(r.audioBytes - m_audioMarkBytes) / (m_audioLast - m_audioMark)
                      : 0;
}

void Client::parseScript()
{
    std::istringstream items(m_o.script);
    for (std::string item; std::getline(items, item, ',');) {
        ScriptStep s;
        if (!parseStep(item, &s.at, &s.packet)) {
            std::fprintf(stderr, "headless: bad --script item \"%s\"\n", item.c_str());
            std::exit(2);
        }
        m_script.push_back(s);
    }
    std::stable_sort(m_script.begin(), m_script.end(),
                     [](const ScriptStep &a, const ScriptStep &b) { return a.at < b.at; });
}

double Client::nextScript() const
{
    return m_scriptAt < m_script.size() ? m_script[m_scriptAt].at : 1e9;
}

void Client::runScript(double sinceFirst)
{
    for (; m_scriptAt < m_script.size() && m_script[m_scriptAt].at <= sinceFirst; m_scriptAt++) {
        const Packet &p = m_script[m_scriptAt].packet;
        if (p.code == kMute) {
            std::fprintf(stderr, "headless: %.2f s mute: the sound pipe closed\n", sinceFirst);
            if (m_audio >= 0)
                close(m_audio);
            m_audio = -1;
            continue;
        }
        std::fprintf(stderr, "headless: %.2f s control %u index %u time %lld\n", sinceFirst, p.code, p.index,
                     static_cast<long long>(p.timeUs));
        send(m_sock, p, nullptr, 0);
    }
}

void Client::onPosition(const Packet &p, Result &r)
{
    static const char kStates[] = "?PpES";
    const char state = kStates[p.code < 5 ? p.code : 0];
    r.positions++;
    r.states += state;
    r.positionUs = p.timeUs;
    std::fprintf(stderr, "headless: position %c %.3f s, %ld audio bytes\n", state, double(p.timeUs) / 1e6,
                 r.audioBytes);
}

// The slot as a binary PPM (the padding byte dropped), or with Export
// as a PAM keeping the alpha.
void Client::dump(const Packet &frame)
{
    if (m_o.dump.empty() || m_map == nullptr)
        return;
    FILE *f = std::fopen(m_o.dump.c_str(), "wb");
    if (!f)
        return;
    const uint32_t channels = m_o.mode == ModeExport ? 4 : 3;
    if (channels == 4)
        std::fprintf(f, "P7\nWIDTH %u\nHEIGHT %u\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n", m_buffers.width,
                     m_buffers.height);
    else
        std::fprintf(f, "P6\n%u %u\n255\n", m_buffers.width, m_buffers.height);
    std::vector<uint8_t> row(size_t(m_buffers.width) * channels);
    const uint8_t *slot = m_map + size_t(frame.index) * m_buffers.stride * m_buffers.height;
    for (uint32_t y = 0; y < m_buffers.height; y++) {
        const uint8_t *in = slot + size_t(y) * m_buffers.stride;
        for (uint32_t x = 0; x < m_buffers.width; x++)
            std::copy(in + x * 4, in + x * 4 + channels, row.begin() + x * channels);
        std::fwrite(row.data(), 1, row.size(), f);
    }
    std::fclose(f);
}

} // namespace headless
