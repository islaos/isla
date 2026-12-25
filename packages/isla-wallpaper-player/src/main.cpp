// isla-wallpaper-player: decodes one video or picture for Isla out of process; Landlock and seccomp first, then Open on fd 3 picks the mode.
#include "core/log.h"
#include "modes/modes.h"
#include "sys/channel.h"
#include "sys/landlock.h"
#include "sys/limits.h"
#include "sys/seccomp/seccomp.h"

#include <clocale>
#include <csignal>

using namespace player;

int main()
{
    startedUs();
    // Isla closes the log pipe after its 20 lines: a write must fail, not
    // kill the player.
    std::signal(SIGPIPE, SIG_IGN);
    // Before any packet, any file and any thread. A kernel too old for
    // Landlock's truncate right gets a reason Isla can show, then the exit.
    const Landlock landlock = installLandlock();
    if (landlock == Landlock::Unsupported)
        Channel(3).fail(wallproto::ErrorKernel);
    if (landlock != Landlock::Applied || !installLimits() || !installSeccomp())
        return 1;
    // mpv needs the C locale for its number parsing.
    std::setlocale(LC_NUMERIC, "C");
    Channel channel(3);
    wallproto::Packet open;
    int videoFd = -1;
    // The first packet is Open (the Session refuses anything else).
    channel.next(true, &open, &videoFd);
    switch (open.mode) {
    case wallproto::ModePlay:
        runPlay(channel, videoFd);
    case wallproto::ModePreview:
        runPreview(channel, videoFd);
    case wallproto::ModeView:
        runView(channel, videoFd);
    case wallproto::ModeWatch:
        runWatch(channel, videoFd);
    case wallproto::ModeExport:
        runExport(channel, videoFd);
    default:
        runStill(channel, videoFd);
    }
}
