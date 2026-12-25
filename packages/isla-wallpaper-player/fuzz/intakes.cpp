// Fuzz target: Isla's intakes (Play, Preview, Still, View, Watch, Export) fed checked packet sequences at fuzzed times, each verdict checked against a shadow of the rules they promise.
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
    uint32_t limit = 0;             // frames per window
    uint32_t width = 0, height = 0; // the dmabufs'
    int64_t durationUs = 0;
    int stage = 0; // View: 0 Open, 1 Ready, 2 Buffers, 3 the frame
    std::deque<int64_t> passed;
    std::deque<int64_t> positions;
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

// The box: Play's buffers equal it, Watch's fit inside it.
struct Box
{
    uint32_t width, height;
    bool within;
};

void poolBuffers(PlayIntake &in, Shadow &s, const Packet &p, Box box)
{
    const Verdict v = in.buffers(p);
    require(v != Verdict::Drop);
    if (v == Verdict::Accept && p.mode == TransportDmabuf) {
        const bool sized = box.within ? p.width <= box.width && p.height <= box.height
                                      : p.width == box.width && p.height == box.height;
        require(s.ready && !s.dmabuf && !s.fallback && p.index == kPool && sized);
        s.dmabuf = true;
        s.width = p.width, s.height = p.height;
    } else if (v == Verdict::Accept) {
        require(s.fallback && s.dmabuf && !s.memfd && p.index == kPool && p.stride == s.width * 4);
        require(p.width == s.width && p.height == s.height);
        s.memfd = true;
    }
}

void pool(PlayIntake &in, Shadow &s, const Packet &p, bool fenced, int64_t now, Box box)
{
    if (p.kind == Ready) {
        const Verdict v = in.ready(p);
        require((v == Verdict::Accept) == (!s.ready && !s.dmabuf));
        if (v == Verdict::Accept)
            s.ready = true, s.limit = limitOf(p.fpsMilli);
    } else if (p.kind == Buffers) {
        poolBuffers(in, s, p, box);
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

// Watch's Ready keeps the duration; its positions come after Ready, at
// most 8 in any sliding second, never far past the end.
void watch(WatchIntake &in, Shadow &s, const Packet &p, bool fenced, int64_t now, Box box)
{
    if (p.kind == Ready) {
        const bool fresh = !s.ready && !s.dmabuf;
        const Verdict v = in.ready(p);
        require((v == Verdict::Accept) == fresh);
        if (v == Verdict::Accept)
            s.ready = true, s.limit = limitOf(p.fpsMilli), s.durationUs = p.timeUs;
    } else if (p.kind == Position) {
        const Verdict v = in.position(p, now);
        require(v != Verdict::Drop);
        if (v != Verdict::Accept)
            return;
        require(s.ready && (s.durationUs == 0 || p.timeUs <= s.durationUs + 1000000));
        while (!s.positions.empty() && s.positions.front() <= now - kSecondNs)
            s.positions.pop_front();
        s.positions.push_back(now);
        require(s.positions.size() <= WatchIntake::kMaxPositions);
    } else {
        pool(in, s, p, fenced, now, box);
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

// View: Ready (a picture), one fitted one-slot memfd, one Frame{0}, in
// that order and nothing else.
void view(ViewIntake &in, Shadow &s, const Packet &p, bool fenced, Box box)
{
    Verdict v;
    if (p.kind == Ready) {
        v = in.ready(p);
        require((v == Verdict::Accept) == (s.stage == 0 && (p.flags & kReadyImage) != 0));
    } else if (p.kind == Buffers) {
        v = in.buffers(p);
        require(v != Verdict::Accept
                || (s.stage == 1 && p.mode == TransportMemfd && p.index == 1 && p.width <= box.width
                    && p.height <= box.height && uint64_t(p.width) * p.height <= kMaxViewPixels
                    && p.stride == softStride(p.width)));
    } else {
        v = in.frame(p, fenced, 0);
        require(v != Verdict::Accept || (s.stage == 2 && !fenced && p.index == 0));
    }
    require(v != Verdict::Drop);
    if (v == Verdict::Accept)
        s.stage++;
}

// Export: Ready (a picture), one one-slot R G B A memfd at Ready's own
// size, one Frame{0}, in that order and nothing else.
void exporting(ExportIntake &in, Shadow &s, const Packet &p, bool fenced)
{
    Verdict v;
    if (p.kind == Ready) {
        v = in.ready(p);
        require((v == Verdict::Accept) == (s.stage == 0 && (p.flags & kReadyImage) != 0));
        if (v == Verdict::Accept)
            s.width = p.width, s.height = p.height;
    } else if (p.kind == Buffers) {
        v = in.buffers(p);
        require(v != Verdict::Accept
                || (s.stage == 1 && p.mode == TransportMemfd && p.index == 1 && p.width == s.width
                    && p.height == s.height && p.fourcc == kAbgr8888 && p.stride == softStride(p.width)
                    && uint64_t(p.width) * p.height <= kMaxImagePixels));
    } else {
        v = in.frame(p, fenced, 0);
        require(v != Verdict::Accept || (s.stage == 2 && !fenced && p.index == 0));
    }
    require(v != Verdict::Drop);
    if (v == Verdict::Accept)
        s.stage++;
}

} // namespace

// The first record picks the mode (Play, Preview, Still, View, Watch, Export) and
// the box; each record then is one packet (its kind forced to Ready,
// Buffers, Frame or, in Watch, Position; or Isla's Fallback in Play and
// Watch), sent after a fuzzed pause, with the fd count Isla saw.
void intakes(const uint8_t *data, size_t size)
{
    if (size < kRecord)
        return;
    Packet first;
    std::memcpy(&first, data + 2, sizeof first);
    const auto fit = [](uint32_t v, uint32_t max) { return v >= 16 && v <= max ? v : 16 + v % (max - 15); };
    const uint32_t mode = data[0] % 6, width = fit(first.width, kMaxWidth), height = fit(first.height, kMaxHeight);
    const bool pooled = mode == 0 || mode == 4;
    PlayIntake play(width, height);
    WatchIntake watching(width, height);
    const uint32_t maxSlots = mode == 2 ? 1 : kMaxSlots;
    SoftIntake soft(width, height, maxSlots, mode == 2);
    ViewIntake viewing(width, height);
    ExportIntake exports;
    Shadow s;
    int64_t now = kSecondNs;
    static const Kind kinds[] = {Ready, Buffers, Frame, Frame, Position, Position};
    for (size_t at = kRecord; at + kRecord <= size; at += kRecord) {
        Packet p;
        std::memcpy(&p, data + at + 2, sizeof p);
        const int fds = data[at + 1] & 3;
        now += int64_t(data[at + 1] >> 2) * 1000000;
        if (pooled && data[at] % 6 == 4) {
            play.fallbackSent();
            watching.fallbackSent();
            s.fallback = true;
            continue;
        }
        p.magic = kMagic;
        p.kind = kinds[data[at] % (mode == 4 ? 6 : 4)];
        if (!checkForIsla(p, fds))
            continue;
        if (mode == 0)
            fuzz::pool(play, s, p, fds == 1, now, {width, height, false});
        else if (mode == 4)
            fuzz::watch(watching, s, p, fds == 1, now, {width, height, true});
        else if (mode == 3)
            fuzz::view(viewing, s, p, fds == 1, {width, height, true});
        else if (mode == 5)
            fuzz::exporting(exports, s, p, fds == 1);
        else
            fuzz::soft(soft, s, p, fds == 1, now, maxSlots, mode == 2);
    }
}

} // namespace fuzz
