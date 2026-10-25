// The headless client: Isla's side of the protocol with nothing on screen, for tests and measurements.
#pragma once

#include "check.h"
#include "importer.h"
#include "intake.h"
#include "logpipe.h"
#include "wallproto.h"

#include <cstdint>
#include <string>
#include <vector>

namespace headless {

struct Options
{
    std::string player;
    std::string video;
    std::vector<std::string> wrap; // an argv prefix (bwrap ...)
    uint32_t mode = wallproto::ModePlay;
    uint32_t decoder = wallproto::DecoderAuto;
    uint32_t width = 1920, height = 1080;
    uint32_t device = 128;
    uint32_t flags = 0;
    bool fallback = false; // answer Buffers{Dmabuf} with Fallback
    bool check = false;    // read the counter stripes and patches back
    double seconds = 5;    // Play and Preview: how long before Quit
    double timeout = 10;   // no frame for this long: a hang
};

struct Result
{
    std::string error;          // empty when the conversation went right
    uint32_t readyDecoder = 0;  // Ready's
    uint32_t transport = 0;     // the last Buffers'
    uint32_t playerError = 0;   // Error's code
    long frames = 0;
    double firstFrameMs = 0;
    double fps = 0;
    int exitStatus = -1;
    double playerCpu = 0; // % of one core
    int logLines = 0;     // stderr lines read (20 at most, as Isla)
    long logBytes = 0;
    bool logClosed = false; // the pipe closed after the 20th line
};

class Client
{
public:
    explicit Client(const Options &options);
    Result run();
    const FrameCheck &check() const { return m_check; }

private:
    int spawn();
    bool converse(Result &r);
    bool onPacket(const wallproto::Packet &p, int *fds, int count, Result &r);
    wallproto::Verdict intake(const wallproto::Packet &p, int count);
    bool onBuffers(const wallproto::Packet &p, int *fds, int count, Result &r);
    bool onFrame(const wallproto::Packet &p, int *fds, int count, Result &r);
    void finish(Result &r);

    const Options &m_o;
    // Isla's rules for what the player may send, per mode.
    wallproto::PlayIntake m_play;
    wallproto::SoftIntake m_soft;
    LogPipe m_log;
    int m_sock = -1;
    int m_pid = -1;
    Importer m_importer;
    FrameCheck m_check;
    wallproto::Packet m_buffers = {};
    bool m_haveBuffers = false;
    bool m_gpuOpen = false;
    uint8_t *m_map = nullptr;
    size_t m_mapBytes = 0;
    int m_held = -1;
    bool m_played = false;
    std::vector<uint8_t> m_rows;
};

} // namespace headless
