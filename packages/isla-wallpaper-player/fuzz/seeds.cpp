// Writes the fuzz harness's seed corpus: valid conversations as harness records (op, fd count, packet), one file each, into the directory given.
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
    Packet p = make(Open);
    p.mode = mode;
    p.width = mode == ModePlay ? 2560 : 320;
    p.height = mode == ModePlay ? 1440 : 180;
    p.flags = flags;
    p.device = mode == ModePlay ? 129 : 0;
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
    write(dir + "/play", {{0, 2, open(ModePlay, kFlagPreroll | kFlagCap30)}, {1, 1, ready}, {2, 1, dmabufs},
                          {1, 4, dmabufs}, {3, 1, indexed(Frame, 0)}, {0, 1, make(Play)}, {3, 1, indexed(Frame, 1)},
                          {0, 2, indexed(Release, 0)}, {0, 1, make(Quit)}});
    write(dir + "/fallback", {{0, 2, open(ModePlay, 0)}, {2, 1, dmabufs}, {3, 1, indexed(Frame, 0)},
                              {0, 1, make(Fallback)}, {2, 2, memfd}, {1, 2, memfd}, {3, 1, indexed(Frame, 1)},
                              {0, 1, indexed(Release, 1)}});
    write(dir + "/preview", {{0, 2, open(ModePreview, 0)}, {1, 1, ready}, {3, 1, indexed(Frame, 7)},
                             {0, 1, make(Quit)}});
    Packet error = make(Error);
    error.code = ErrorTooLarge;
    write(dir + "/still", {{0, 2, open(ModeStill, 0)}, {1, 1, error}, {4, 72, make(Quit)}});
    // Intake: op 0 picks Play (Ready, Buffers, Frame by op % 4; op 4 is
    // Isla's Fallback); the fd byte is the fd count plus 33 ms after it.
    const uint8_t fenced = 1 | 33 << 2, bare = 33 << 2;
    Packet open1440 = open(ModePlay, 0);
    Packet slots = memfd;
    slots.stride = 2560 * 4;
    write(dir + "/intake-play", {{0, 0, open1440}, {0, 0, ready}, {1, 3, dmabufs}, {2, fenced, indexed(Frame, 0)},
                                 {2, fenced, indexed(Frame, 1)}, {4, 0, make(Quit)}, {1, 1, slots},
                                 {2, bare, indexed(Frame, 2)}, {2, bare, indexed(Frame, 0)}});
    Packet preview = open(ModePreview, 0);
    Packet tiles = memfd;
    tiles.width = 320, tiles.height = 180, tiles.stride = 1280, tiles.index = 60;
    write(dir + "/intake-preview", {{1, 0, preview}, {0, 0, ready}, {1, 1, tiles}, {2, bare, indexed(Frame, 0)},
                                    {2, bare, indexed(Frame, 59)}});
    return 0;
}
