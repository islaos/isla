// What the modes share: the eventfd mpv wakes, the Ready packet, the wait on the socket and mpv, and one frame's render call.
#pragma once

#include "../core/policy.h"
#include "../media/media.h"
#include "../sys/channel.h"

namespace player {

// The eventfd both mpv callbacks write; exits on failure.
int makeWakeFd(Channel &channel);

// Ready for the probed source (as stored, before any rotation), the
// decoder that runs and the mode's codecs and flags.
wallproto::Packet readyPacket(const Probe &probe, wallproto::Decoder decoder, Accept accept);

struct Woken
{
    bool socket = false;
    bool media = false;
};
// Waits for a packet or mpv, at most `timeoutMs` (-1: no limit).
Woken waitFor(Channel &channel, int wakeFd, int timeoutMs);

// The frame mpv has ready, consumed without drawing it (mpv's video
// output still sees it taken, so it never waits 200 ms for it).
void skipFrame(mpv_render_context *render);
// mpv's display time of the frame it has ready (ns, 0 when none).
int64_t frameTarget(mpv_render_context *render);

// Exits with ErrorDecodeFailed when mpv ended the file in error.
void checkEnded(Channel &channel, const Media &media, const Probe &probe);

} // namespace player
