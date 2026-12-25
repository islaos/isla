// Writes the fuzz harness's seed corpus into the directory given: valid conversations as harness records (op, fd count, packet), one file each, and crafted pictures for the header target.
#include "wallproto.h"

#include <cstdio>
#include <string>
#include <vector>

using namespace wallproto;

namespace {

struct Record
{
    uint8_t op;  // 0 Isla's packet, 1 the player's (checkForIsla), 2 Buffers sent, 3 Frame sent, 4 raw datagram
    uint8_t fds; // the harness reads (fds % 6) - 1; for a raw datagram its length
    Packet packet;
};

Packet open(uint32_t mode, uint32_t flags)
{
    const bool large = mode == ModePlay || mode == ModeWatch || mode == ModeView;
    Packet p = make(Open);
    p.mode = mode;
    p.decoder = mode == ModeView ? DecoderCpu : DecoderAuto;
    p.width = large ? 2560 : 320;
    p.height = large ? 1440 : 180;
    p.flags = flags;
    p.device = mode == ModePlay || mode == ModeWatch ? 129 : 0;
    return p;
}

Packet indexed(Kind kind, uint32_t index)
{
    Packet p = make(kind);
    p.index = index;
    return p;
}

void write(const std::string &path, const std::vector<Record> &records)
{
    FILE *f = std::fopen(path.c_str(), "wb");
    if (!f)
        return;
    for (const Record &r : records) {
        std::fputc(r.op, f);
        std::fputc(r.fds, f);
        std::fwrite(&r.packet, sizeof r.packet, 1, f);
    }
    std::fclose(f);
}

Packet control(uint32_t code, uint32_t index, int64_t timeUs)
{
    Packet p = make(Control);
    p.code = code;
    p.index = index;
    p.timeUs = timeUs;
    return p;
}

Packet position(uint32_t state, int64_t timeUs)
{
    Packet p = make(Position);
    p.code = state;
    p.timeUs = timeUs;
    return p;
}

// View and Watch: the conversations of the viewer's picture and video,
// and their intakes (op 3 picks View, op 4 Watch; in Watch op 5 is a
// Position).
void viewer(const std::string &dir, const Packet &dmabufs, uint8_t fenced, uint8_t bare)
{
    Packet picture = make(Ready);
    picture.width = 6000, picture.height = 4000, picture.code = CodecJpeg, picture.decoder = DecoderCpu;
    picture.flags = kReadyImage;
    Packet slot = make(Buffers);
    slot.mode = TransportMemfd, slot.width = 2160, slot.height = 1440, slot.index = 1;
    slot.stride = softStride(2160), slot.fourcc = kXbgr8888;
    // fds bytes: 1 means 0 fds, 2 means 1, 3 means 2.
    write(dir + "/view", {{0, 2, open(ModeView, 0)},
                          {1, 1, picture},
                          {2, 2, slot},
                          {1, 2, slot},
                          {3, 1, indexed(Frame, 0)},
                          {0, 1, make(Quit)}});
    write(dir + "/intake-view", {{3, 0, open(ModeView, 0)}, {0, 0, picture}, {1, 1, slot}, {2, bare, make(Frame)}});
    // Export: no box, the picture's own size with alpha.
    Packet exporting = make(Open);
    exporting.mode = ModeExport, exporting.decoder = DecoderCpu;
    Packet full = slot;
    full.width = 6000, full.height = 4000, full.stride = softStride(6000), full.fourcc = kAbgr8888;
    write(dir + "/export", {{0, 2, exporting}, {1, 1, picture}, {2, 2, full}, {1, 2, full}, {3, 1, indexed(Frame, 0)}});
    write(dir + "/intake-export", {{5, 0, exporting}, {0, 0, picture}, {1, 1, full}, {2, bare, make(Frame)}});
    Packet video = make(Ready);
    video.width = 1920, video.height = 1080, video.code = CodecVp9, video.decoder = DecoderCpu;
    video.fpsMilli = 30000, video.timeUs = 60000000, video.flags = kReadyAudio;
    Packet fitted = dmabufs;
    fitted.width = 1920, fitted.height = 1080, fitted.stride = 7680;
    Packet memfd = fitted;
    memfd.mode = TransportMemfd;
    write(dir + "/watch", {{0, 3, open(ModeWatch, kFlagPreroll | kFlagAudio | kFlagLoop)},
                           {1, 1, video},
                           {2, 1, fitted},
                           {3, 1, indexed(Frame, 0)},
                           {0, 1, make(Play)},
                           {0, 1, control(ControlSpeed, 1500, 0)},
                           {0, 1, control(ControlSeek, 0, 30000000)},
                           {1, 1, position(StateSeeked, 30000000)},
                           {0, 1, control(ControlAudioDelay, 0, -120000)},
                           {0, 2, indexed(Release, 0)},
                           {0, 1, control(ControlPause, 0, 0)},
                           {0, 1, make(Quit)}});
    write(dir + "/intake-watch", {{4, 0, open(ModeWatch, kFlagPreroll)},
                                  {0, 0, video},
                                  {1, 3, fitted},
                                  {2, fenced, indexed(Frame, 0)},
                                  {5, bare, position(StatePaused, 0)},
                                  {5, bare, position(StatePlaying, 250000)},
                                  {4, 0, make(Quit)},
                                  {1, 1, memfd},
                                  {2, bare, indexed(Frame, 1)},
                                  {5, bare, position(StateEnded, 60000000)}});
}

void bytes(const std::string &path, const std::vector<uint8_t> &data)
{
    if (FILE *f = std::fopen(path.c_str(), "wb")) {
        std::fwrite(data.data(), 1, data.size(), f);
        std::fclose(f);
    }
}

// Pictures for the header target: a 16x16 extended WebP canvas over a
// 12000x12000 lossless chunk; a JPEG with a SOF9 before a 12000x12000
// SOF0; one whose 12000x12000 SOF0 hides in a DQT's tail.
void pictures(const std::string &dir)
{
    bytes(dir + "/webp-chunk",
          {'R', 'I', 'F', 'F', 36, 0,  0, 0, 'W', 'E', 'B', 'P', 'V', 'P', '8', 'X', 10,   0,    0,    0,    0,    0,
           0,   0,   15,  0,   0,  15, 0, 0, 'V', 'P', '8', 'L', 6,   0,   0,   0,   0x2f, 0xdf, 0xee, 0xb7, 0x0b, 0});
    const std::vector<uint8_t> big = {0xff, 0xc0, 0, 11, 8, 0x2e, 0xe0, 0x2e, 0xe0, 1, 1, 0x11, 0};
    const std::vector<uint8_t> scan = {0xff, 0xda, 0, 8, 1, 1, 0, 0, 0x3f, 0, 0, 0, 0xff, 0xd9};
    std::vector<uint8_t> sof9 = {0xff, 0xd8, 0xff, 0xc9, 0, 11, 8, 0, 16, 0, 16, 1, 1, 0x11, 0};
    sof9.insert(sof9.end(), big.begin(), big.end());
    sof9.insert(sof9.end(), scan.begin(), scan.end());
    bytes(dir + "/jpeg-sof9", sof9);
    std::vector<uint8_t> dqt = {0xff, 0xd8, 0xff, 0xc0, 0, 11, 8, 0, 16, 0, 16, 1, 1, 0x11, 0, 0xff, 0xdb, 0, 80, 0};
    dqt.insert(dqt.end(), 64, 1);
    dqt.insert(dqt.end(), big.begin(), big.end());
    dqt.insert(dqt.end(), scan.begin(), scan.end());
    bytes(dir + "/jpeg-dqt", dqt);
}

} // namespace

int main(int argc, char **argv)
{
    if (argc != 2)
        return 2;
    const std::string dir = argv[1];
    Packet ready = make(Ready);
    ready.width = 2560;
    ready.height = 1440;
    ready.code = CodecH264;
    ready.decoder = DecoderGpu;
    ready.fpsMilli = 30000;
    Packet dmabufs = make(Buffers);
    dmabufs.mode = TransportDmabuf;
    dmabufs.width = 2560;
    dmabufs.height = 1440;
    dmabufs.index = kPool;
    dmabufs.stride = 10240;
    dmabufs.fourcc = kAbgr8888;
    Packet memfd = dmabufs;
    memfd.mode = TransportMemfd;
    memfd.index = 3;
    // fds bytes: 1 means 0 fds, 2 means 1, 4 means 3.
    write(dir + "/play", {{0, 2, open(ModePlay, kFlagPreroll | kFlagCap30)},
                          {1, 1, ready},
                          {2, 1, dmabufs},
                          {1, 4, dmabufs},
                          {3, 1, indexed(Frame, 0)},
                          {0, 1, make(Play)},
                          {3, 1, indexed(Frame, 1)},
                          {0, 2, indexed(Release, 0)},
                          {0, 1, make(Quit)}});
    write(dir + "/fallback", {{0, 2, open(ModePlay, 0)},
                              {2, 1, dmabufs},
                              {3, 1, indexed(Frame, 0)},
                              {0, 1, make(Fallback)},
                              {2, 2, memfd},
                              {1, 2, memfd},
                              {3, 1, indexed(Frame, 1)},
                              {0, 1, indexed(Release, 1)}});
    write(dir + "/preview",
          {{0, 2, open(ModePreview, 0)}, {1, 1, ready}, {3, 1, indexed(Frame, 7)}, {0, 1, make(Quit)}});
    Packet error = make(Error);
    error.code = ErrorTooLarge;
    write(dir + "/still", {{0, 2, open(ModeStill, 0)}, {1, 1, error}, {4, 72, make(Quit)}});
    // Intake: op 0 picks Play (Ready, Buffers, Frame by op % 4; op 4 is
    // Isla's Fallback); the fd byte is the fd count plus 33 ms after it.
    const uint8_t fenced = 1 | 33 << 2, bare = 33 << 2;
    viewer(dir, dmabufs, fenced, bare);
    Packet open1440 = open(ModePlay, 0);
    Packet slots = memfd;
    slots.stride = 2560 * 4;
    write(dir + "/intake-play", {{0, 0, open1440},
                                 {0, 0, ready},
                                 {1, 3, dmabufs},
                                 {2, fenced, indexed(Frame, 0)},
                                 {2, fenced, indexed(Frame, 1)},
                                 {4, 0, make(Quit)},
                                 {1, 1, slots},
                                 {2, bare, indexed(Frame, 2)},
                                 {2, bare, indexed(Frame, 0)}});
    Packet preview = open(ModePreview, 0);
    Packet tiles = memfd;
    tiles.width = 320, tiles.height = 180, tiles.stride = 1280, tiles.index = 60;
    write(dir + "/intake-preview",
          {{1, 0, preview}, {0, 0, ready}, {1, 1, tiles}, {2, bare, indexed(Frame, 0)}, {2, bare, indexed(Frame, 59)}});
    pictures(dir);
    return 0;
}
