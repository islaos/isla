// isla-wallpaper-headless: runs the player as Isla would, with nothing on screen, and prints one summary line.
#include "client.h"

#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fcntl.h>
#include <sstream>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <unistd.h>

using namespace headless;
using namespace wallproto;

namespace {

const char kUsage[] = "usage: isla-wallpaper-headless [--mode play|preview|still|view|watch|export] [--decoder auto|gpu|cpu]\n"
                      "  [--size WxH] [--device MINOR] [--cap30] [--preroll] [--fallback] [--check]\n"
                      "  [--audio] [--loop] [--script 'S:pause|resume|seek=MS|speed=PERMILLE|loop=0|1|delay=US|mute,...']\n"
                      "  [--dump FILE.ppm|FILE.pam] [--seconds S] [--timeout S] [--wrap 'ARGV PREFIX'] PLAYER VIDEO\n";

uint32_t pick(const char *value, const char *const names[], uint32_t first)
{
    for (uint32_t i = 0; names[i]; i++)
        if (std::strcmp(value, names[i]) == 0)
            return first + i;
    std::fputs(kUsage, stderr);
    std::exit(2);
}

void parseValue(Options &o, const std::string &key, const char *value)
{
    static const char *const modes[] = {"play", "preview", "still", "view", "watch", "export", nullptr};
    static const char *const decoders[] = {"auto", "gpu", "cpu", nullptr};
    if (key == "--mode")
        o.mode = pick(value, modes, ModePlay);
    else if (key == "--decoder")
        o.decoder = pick(value, decoders, DecoderAuto);
    else if (key == "--size")
        std::sscanf(value, "%ux%u", &o.width, &o.height);
    else if (key == "--device")
        o.device = uint32_t(std::atoi(value));
    else if (key == "--seconds")
        o.seconds = std::atof(value);
    else if (key == "--timeout")
        o.timeout = std::atof(value);
    else if (key == "--script")
        o.script = value;
    else if (key == "--dump")
        o.dump = value;
    else if (key == "--wrap") {
        for (std::istringstream words(value); words.good();) {
            std::string w;
            if (words >> w)
                o.wrap.push_back(w);
        }
        // An empty prefix would run the player unsandboxed unnoticed.
        if (o.wrap.empty())
            pick("", modes, 0);
    } else {
        pick("", modes, 0); // unknown: usage
    }
}

Options parse(int argc, char **argv)
{
    Options o;
    std::vector<std::string> positional;
    for (int i = 1; i < argc; i++) {
        const std::string a = argv[i];
        if (a == "--cap30")
            o.flags |= kFlagCap30;
        else if (a == "--preroll")
            o.flags |= kFlagPreroll;
        else if (a == "--fallback")
            o.fallback = true;
        else if (a == "--audio")
            o.flags |= kFlagAudio;
        else if (a == "--loop")
            o.flags |= kFlagLoop;
        else if (a == "--check")
            o.check = true;
        else if (a.rfind("--", 0) == 0 && i + 1 < argc)
            parseValue(o, a, argv[++i]);
        else
            positional.push_back(a);
    }
    if (positional.size() != 2) {
        std::fputs(kUsage, stderr);
        std::exit(2);
    }
    o.player = positional[0];
    o.video = positional[1];
    return o;
}

} // namespace

// The player as Isla runs it: the socket on fd 3, /dev/null on 0 and 1,
// stderr a pipe this client reads as Isla does; nothing else open.
int Client::spawn()
{
    int sv[2], log[2];
    if (socketpair(AF_UNIX, SOCK_SEQPACKET | SOCK_CLOEXEC, 0, sv) != 0 || pipe2(log, O_CLOEXEC) != 0)
        std::exit(2);
    fcntl(log[0], F_SETFL, O_NONBLOCK);
    m_pid = fork();
    if (m_pid == 0) {
        const int null = open("/dev/null", O_RDWR);
        dup2(null, 0);
        dup2(null, 1);
        dup2(log[1], 2);
        dup2(sv[1], 3);
        close_range(4, ~0U, 0);
        std::vector<char *> args;
        for (const std::string &w : m_o.wrap)
            args.push_back(const_cast<char *>(w.c_str()));
        args.push_back(const_cast<char *>(m_o.player.c_str()));
        args.push_back(nullptr);
        execvp(args[0], args.data());
        _exit(127);
    }
    close(sv[1]);
    close(log[1]);
    m_log.take(log[0]);
    return sv[0];
}

// Quit, then the player's exit within 3 s (killed after that).
void Client::finish(Result &r)
{
    send(m_sock, make(Quit), nullptr, 0);
    int status = 0;
    for (int i = 0; i < 300 && waitpid(m_pid, &status, WNOHANG) == 0; i++) {
        m_log.read();
        usleep(10000);
    }
    if (waitpid(m_pid, &status, WNOHANG) == 0) {
        kill(m_pid, SIGKILL);
        waitpid(m_pid, &status, 0);
        if (r.error.empty())
            r.error = "player did not exit";
    }
    m_log.read();
    r.exitStatus = WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status);
    rusage kids;
    getrusage(RUSAGE_CHILDREN, &kids);
    const double cpu = double(kids.ru_utime.tv_sec + kids.ru_stime.tv_sec)
                       + double(kids.ru_utime.tv_usec + kids.ru_stime.tv_usec) / 1e6;
    const double wall = r.frames > 0 ? r.firstFrameMs / 1000 + m_o.seconds : m_o.timeout;
    r.playerCpu = 100 * cpu / wall;
    r.logLines = m_log.lines();
    r.logBytes = m_log.bytes();
    r.logClosed = m_log.closedEarly();
    close(m_sock);
}

int main(int argc, char **argv)
{
    std::signal(SIGPIPE, SIG_IGN);
    const Options o = parse(argc, argv);
    Client client(o);
    const Result r = client.run();
    const bool ok = r.error.empty() && r.exitStatus == 0 && (!o.check || client.check().ok());
    static const char *const decoders[] = {"none", "gpu", "cpu"};
    static const char *const transports[] = {"none", "dmabuf", "memfd"};
    std::printf("headless: %s decoder=%s transport=%s frames=%ld first_ms=%.0f fps=%.2f player_cpu=%.1f exit=%d",
                ok ? "ok" : "FAIL", decoders[r.readyDecoder > 2 ? 0 : r.readyDecoder],
                transports[r.transport > 2 ? 0 : r.transport], r.frames, r.firstFrameMs, r.fps, r.playerCpu,
                r.exitStatus);
    if (o.check) {
        std::printf(" ");
        client.check().print(stdout);
    }
    if (!r.error.empty())
        std::printf(" error=\"%s\" code=%u", r.error.c_str(), r.playerError);
    if (o.mode == ModeView || o.mode == ModeWatch || o.mode == ModeExport)
        std::printf(" ready=%ux%u flags=%u buffer=%ux%u", r.readyWidth, r.readyHeight, r.readyFlags, r.bufferWidth,
                    r.bufferHeight);
    if (o.mode == ModeWatch)
        std::printf(" positions=%ld states=%s last_s=%.3f audio_bytes=%ld audio_rate=%.0f", r.positions,
                    r.states.c_str(), double(r.positionUs) / 1e6, r.audioBytes, r.audioRate);
    std::printf(" log=%d/%ldB%s\n", r.logLines, r.logBytes, r.logClosed ? "/closed" : "");
    return ok ? 0 : 1;
}
