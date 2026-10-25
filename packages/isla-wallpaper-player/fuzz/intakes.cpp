// Fuzz target: Isla's PlayIntake and SoftIntake fed checked packet sequences at fuzzed times, each verdict checked against a shadow of the rules they promise.
#include "intake.h"
#include "targets.h"
#include "wallproto.h"

#include <cstring>
#include <deque>

using namespace wallproto;

namespace fuzz {

namespace {

constexpr size_t kRecord = 2 + sizeof(Packet);
constexpr int64_t kSecondNs = 1000000000;

// What the intake has accepted so far, and the frames its rate cap let by.
struct Shadow
{
    bool ready = false;
    bool dmabuf = false;
    bool memfd = false;
    bool fallback = false;
    uint32_t count = 0;
    uint32_t limit = 0; // frames per window
    std::deque<int64_t> passed;
};

// The rate cap: windows of one second hold `limit` frames each, so any
// sliding second holds at most two windows' worth.
void checkRate(Shadow &s, int64_t now)
{
    while (!s.passed.empty() && s.passed.front() <= now - kSecondNs)
        s.passed.pop_front();
    s.passed.push_back(now);
    require(s.passed.size() <= size_t(2 * s.limit));
}

uint32_t limitOf(uint32_t fpsMilli)
{
    return (fpsMilli > 0 ? (fpsMilli + 999) / 1000 : 30) * 2 + 4;
}

void play(PlayIntake &in, Shadow &s, const Packet &p, bool fenced, int64_t now, uint32_t width)
{
    if (p.kind == Ready) {
        const Verdict v = in.ready(p);
        require((v == Verdict::Accept) == (!s.ready && !s.dmabuf));
        if (v == Verdict::Accept)
            s.ready = true, s.limit = limitOf(p.fpsMilli);
    } else if (p.kind == Buffers) {
        const Verdict v = in.buffers(p);
        require(v != Verdict::Drop);
        if (v == Verdict::Accept && p.mode == TransportDmabuf) {
            require(s.ready && !s.dmabuf && !s.fallback && p.index == kPool);
            s.dmabuf = true;
        } else if (v == Verdict::Accept) {
            require(s.fallback && !s.memfd && p.index == kPool && p.stride == width * 4);
            s.memfd = true;
        }
    } else {
        const Verdict v = in.frame(p, fenced, now);
        if (v == Verdict::Malformed)
            return;
        require(s.dmabuf && p.index < kPool);
        if (s.memfd)
            require(v == Verdict::Accept && !fenced);
        else
            require(fenced && (v == Verdict::Drop) == s.fallback);
        checkRate(s, now);
    }
}

void soft(SoftIntake &in, Shadow &s, const Packet &p, bool fenced, int64_t now, uint32_t maxSlots, bool exact)
{
    if (p.kind == Ready) {
        const Verdict v = in.ready(p);
        require((v == Verdict::Accept) == (!s.ready && s.count == 0));
        if (v == Verdict::Accept)
            s.ready = true, s.limit = limitOf(p.fpsMilli < 30000 ? p.fpsMilli : 30000);
    } else if (p.kind == Buffers) {
        const Verdict v = in.buffers(p);
        require(v != Verdict::Drop);
        if (v == Verdict::Accept) {
            require(s.ready && s.count == 0 && p.mode == TransportMemfd && p.index >= 1 && p.index <= maxSlots);
            require(!exact || p.index == maxSlots);
            require(p.stride == (p.width * 4 + 63) / 64 * 64);
            s.count = p.index;
        }
    } else {
        const Verdict v = in.frame(p, fenced, now);
        require(v != Verdict::Drop);
        if (v == Verdict::Accept) {
            require(s.count > 0 && !fenced && p.index < s.count);
            checkRate(s, now);
        }
    }
}

} // namespace

// The first record picks the mode and the size; each record then is one
// packet (its kind forced to Ready, Buffers or Frame, or Isla's Fallback),
// sent after a fuzzed pause, with the fd count Isla saw.
void intakes(const uint8_t *data, size_t size)
{
    if (size < kRecord)
        return;
    Packet first;
    std::memcpy(&first, data + 2, sizeof first);
    const auto fit = [](uint32_t v, uint32_t max) { return v >= 16 && v <= max ? v : 16 + v % (max - 15); };
    const uint32_t mode = data[0] % 3, width = fit(first.width, kMaxWidth), height = fit(first.height, kMaxHeight);
    PlayIntake play(width, height);
    const uint32_t maxSlots = mode == 2 ? 1 : kMaxSlots;
    SoftIntake soft(width, height, maxSlots, mode == 2);
    Shadow s;
    int64_t now = kSecondNs;
    static const Kind kinds[] = {Ready, Buffers, Frame, Frame};
    for (size_t at = kRecord; at + kRecord <= size; at += kRecord) {
        Packet p;
        std::memcpy(&p, data + at + 2, sizeof p);
        const int fds = data[at + 1] & 3;
        now += int64_t(data[at + 1] >> 2) * 1000000;
        if (mode == 0 && data[at] % 5 == 4) {
            play.fallbackSent();
            s.fallback = true;
            continue;
        }
        p.magic = kMagic;
        p.kind = kinds[data[at] % 4];
        if (!checkForIsla(p, fds))
            continue;
        if (mode == 0)
            fuzz::play(play, s, p, fds == 1, now, width);
        else
            fuzz::soft(soft, s, p, fds == 1, now, maxSlots, mode == 2);
    }
}

} // namespace fuzz
