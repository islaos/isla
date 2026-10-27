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

// The monotonic clock in seconds.
double now();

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
    double seconds = 5;    // Play, Preview and Watch: how long before Quit
    double timeout = 10;   // no frame for this long: a hang
    std::string script;    // Watch: "SECONDS:pause|resume|seek=MS|speed=PERMILLE|loop=0|1|delay=US|mute,..."
    std::string dump;      // View: write the picture there as a PPM; Export: as a PAM with its alpha
};

struct Result
{
    std::string error;          // empty when the conversation went right
    uint32_t readyDecoder = 0;  // Ready's
    uint32_t readyWidth = 0, readyHeight = 0, readyFlags = 0;
    uint32_t transport = 0;     // the last Buffers'
    uint32_t bufferWidth = 0, bufferHeight = 0;
    uint32_t playerError = 0;   // Error's code
    long frames = 0;
    double firstFrameMs = 0;
    double fps = 0;
    int exitStatus = -1;
    double playerCpu = 0; // % of one core
    int logLines = 0;     // stderr lines read (20 at most, as Isla)
    long logBytes = 0;
    bool logClosed = false; // the pipe closed after the 20th line
    long positions = 0;     // Watch: Position packets
    std::string states;     // their states in order: P playing, p paused, E ended, S seeked
    int64_t positionUs = 0; // the last one's time
    long audioBytes = 0;    // Watch with --audio: PCM bytes read from the pipe
    double audioRate = 0;   // bytes a second after the first 2 s of sound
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
    // viewer.cpp: View, Export and Watch.
    bool pooled() const;
    int openAudio();
    void readAudio(Result &r);
    void parseScript();
    double nextScript() const;
    void runScript(double sinceFirst);
    void onPosition(const wallproto::Packet &p, Result &r);
    void dump(const wallproto::Packet &frame);

    struct ScriptStep
    {
        double at; // seconds after the first frame
        wallproto::Packet packet;
    };

    const Options &m_o;
    // Isla's rules for what the player may send, per mode.
    wallproto::PlayIntake m_play;
    wallproto::SoftIntake m_soft;
    wallproto::ViewIntake m_view;
    wallproto::ExportIntake m_export;
    wallproto::WatchIntake m_watch;
    LogPipe m_log;
    int m_sock = -1;
    int m_pid = -1;
    int m_audio = -1; // the PCM pipe's read end
    double m_audioFirst = 0, m_audioLast = 0, m_audioMark = 0;
    long m_audioMarkBytes = 0;
    std::vector<ScriptStep> m_script;
    size_t m_scriptAt = 0;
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
