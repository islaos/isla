// Play mode: the live wallpaper, cropped to fill the output, looping on Isla's render node through the pool loop.
#include "modes.h"

#include "pool.h"

namespace player {

using namespace wallproto;

void runPlay(Channel &channel, int videoFd)
{
    const Packet open = channel.session().open();
    const int wakeFd = makeWakeFd(channel);
    Media media;
    MediaSetup setup;
    setup.loop = true;
    setup.paused = (open.flags & kFlagPreroll) != 0;
    setup.startUs = open.timeUs;
    if (!media.create(wakeFd, setup))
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
    const PoolSetup pool = {videoFd,
                            wakeFd,
                            decoder,
                            open.width,
                            open.height,
                            (open.flags & kFlagCap30) != 0,
                            readyPacket(probe, decoder, Accept::Video)};
    PlayLoop(channel, media, gpu, probe, pool, nullptr).run(playAsked);
}

} // namespace player
