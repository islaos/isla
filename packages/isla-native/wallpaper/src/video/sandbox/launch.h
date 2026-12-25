// Launch: the sandbox isla-wallpaper-player runs in (a systemd scope with caps, bubblewrap with no home, network, Wayland or D-Bus) and its spawn with the socket on fd 3.
#pragma once

#include <QtCore/qstring.h>
#include <QtCore/qstringlist.h>

// The player binary is ISLA_WALLPAPER_PLAYER (modules/home.nix sets it);
// bubblewrap is ISLA_BWRAP or `bwrap` on PATH. Without both, videos are off.
// The scope (scope.h) wraps it once its probe answered yes; callers wait
// for the first answer with Scope::whenDecided.
namespace Launch {

struct Spawned
{
    int pidfd = -1;       // the player's (bwrap's) pidfd, for Reaper; -1 when it did not start
    bool limited = false; // inside the systemd scope's caps
    int sock = -1;        // Isla's end, close-on-exec, non-blocking
    int log = -1;         // the read end of the player's stderr, non-blocking
};

bool available();
// The argv, scope included. `renderMinor` 0 binds no GPU node (Preview
// and Still); else /dev/dri/renderD<minor>, and every /dev/nvidia* node
// when that node's driver is nvidia.
QStringList argv(int renderMinor);
// Spawns it; pidfd -1 when it could not start.
Spawned spawn(int renderMinor);

} // namespace Launch

// Waits for players Isla is done with, so none is left a zombie: SIGKILL
// after `graceMs` unless it exited, then reaped. GUI thread.
namespace Reaper {
void adopt(int pidfd, int graceMs);
// SIGKILL through the pidfd (no pid reuse race).
void kill(int pidfd);
} // namespace Reaper
