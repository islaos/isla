// Launch and Reaper: the player's argv (scope, bubblewrap, the GPU nodes), its spawn through pidfd_spawn with fds 0 to 3 set, and the reaping of players Isla let go.
#include "launch.h"

#include "scope.h"

#include <QtCore/qdir.h>
#include <QtCore/qfileinfo.h>
#include <QtCore/qhash.h>
#include <QtCore/qsocketnotifier.h>
#include <QtCore/qstandardpaths.h>
#include <QtCore/qtimer.h>

#include <csignal>
#include <fcntl.h>
#include <spawn.h>
#include <sys/socket.h>
#include <sys/syscall.h>
#include <sys/wait.h>
#include <unistd.h>

extern char **environ;

namespace {

// A store path as it is; anything else resolved, since bubblewrap sees
// only the store (a profile's or a build's result link would not be found
// inside).
QString player()
{
    const QFileInfo p(qEnvironmentVariable("ISLA_WALLPAPER_PLAYER"));
    if (!p.isExecutable())
        return {};
    return p.absoluteFilePath().startsWith(QLatin1String("/nix/store/")) ? p.absoluteFilePath() : p.canonicalFilePath();
}

QString bwrap()
{
    const QString p = qEnvironmentVariable("ISLA_BWRAP");
    return !p.isEmpty() ? p : QStandardPaths::findExecutable(QStringLiteral("bwrap"));
}

// The kernel driver behind /dev/dri/renderD<minor> ("nvidia", "i915", ...).
QString driverOf(int minor)
{
    return QFileInfo(QStringLiteral("/sys/dev/char/226:%1/device/driver").arg(minor))
        .symLinkTarget()
        .section(QLatin1Char('/'), -1);
}

void bind(QStringList &a, const QString &flag, const QString &path)
{
    a << flag << path << path;
}

void gpuArgs(QStringList &a, int minor)
{
    if (QFileInfo::exists(QStringLiteral("/run/opengl-driver"))) {
        bind(a, QStringLiteral("--ro-bind"), QStringLiteral("/run/opengl-driver"));
        a << QStringLiteral("--setenv") << QStringLiteral("LD_LIBRARY_PATH")
          << QStringLiteral("/run/opengl-driver/lib");
    }
    bind(a, QStringLiteral("--dev-bind"), QStringLiteral("/dev/dri/renderD%1").arg(minor));
    if (driverOf(minor) != QLatin1String("nvidia")) {
        // Mesa finds its EGL device through libdrm, which reads sysfs:
        // /sys/dev/char (symlinks, dangling but for this one) and the
        // node's own PCI device, read only. NVIDIA's EGL needs neither.
        const QString pci = QFileInfo(QStringLiteral("/sys/dev/char/226:%1/device").arg(minor)).canonicalFilePath();
        if (pci.startsWith(QLatin1String("/sys/devices/"))) {
            bind(a, QStringLiteral("--ro-bind"), QStringLiteral("/sys/dev/char"));
            bind(a, QStringLiteral("--ro-bind"), pci);
        }
        return;
    }
    // nvidia0..N, nvidiactl and nvidia-uvm (CUDA, so NVDEC): never
    // nvidia-uvm-tools (profiling) or nvidia-modeset.
    const QStringList nodes
        = QDir(QStringLiteral("/dev")).entryList({QStringLiteral("nvidia*")}, QDir::System | QDir::NoDotAndDotDot);
    for (const QString &n : nodes) {
        if (n == QLatin1String("nvidia-uvm-tools") || n == QLatin1String("nvidia-modeset"))
            continue;
        bind(a, QStringLiteral("--dev-bind"), QStringLiteral("/dev/") + n);
    }
}

} // namespace

namespace Launch {

bool available()
{
    return !player().isEmpty() && !bwrap().isEmpty();
}

QStringList argv(int renderMinor)
{
    QStringList a;
    a << Scope::prefix();
    a << bwrap() << QStringLiteral("--unshare-all") << QStringLiteral("--die-with-parent")
      << QStringLiteral("--new-session") << QStringLiteral("--cap-drop") << QStringLiteral("ALL")
      << QStringLiteral("--clearenv");
    bind(a, QStringLiteral("--ro-bind"), QStringLiteral("/nix/store"));
    a << QStringLiteral("--dev") << QStringLiteral("/dev") << QStringLiteral("--proc") << QStringLiteral("/proc")
      << QStringLiteral("--tmpfs") << QStringLiteral("/tmp");
    if (renderMinor > 0)
        gpuArgs(a, renderMinor);
    a << QStringLiteral("--") << player();
    return a;
}

Spawned spawn(int renderMinor)
{
    Spawned s;
    if (!available())
        return s;
    int sv[2], logp[2];
    if (socketpair(AF_UNIX, SOCK_SEQPACKET | SOCK_CLOEXEC, 0, sv) != 0)
        return s;
    if (pipe2(logp, O_CLOEXEC) != 0) {
        close(sv[0]);
        close(sv[1]);
        return s;
    }
    // Above 3, so dup2 onto 3 always copies (and clears close-on-exec).
    const int child = fcntl(sv[1], F_DUPFD_CLOEXEC, 10);
    close(sv[1]);
    const QStringList args = argv(renderMinor);
    s.limited = args.first() != bwrap();
    QList<QByteArray> bytes;
    std::vector<char *> argp;
    for (const QString &arg : args)
        bytes << arg.toLocal8Bit();
    for (QByteArray &b : bytes)
        argp.push_back(b.data());
    argp.push_back(nullptr);

    posix_spawn_file_actions_t fa;
    posix_spawn_file_actions_init(&fa);
    posix_spawn_file_actions_addopen(&fa, 0, "/dev/null", O_RDONLY, 0);
    posix_spawn_file_actions_addopen(&fa, 1, "/dev/null", O_WRONLY, 0);
    posix_spawn_file_actions_adddup2(&fa, logp[1], 2);
    posix_spawn_file_actions_adddup2(&fa, child, 3);
    posix_spawn_file_actions_addclosefrom_np(&fa, 4);
    posix_spawnattr_t attr;
    posix_spawnattr_init(&attr);
    sigset_t none, all;
    sigemptyset(&none);
    sigfillset(&all);
    posix_spawnattr_setsigmask(&attr, &none);
    posix_spawnattr_setsigdefault(&attr, &all);
    posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_SETSIGDEF);
    int pidfd = -1;
    const int err = pidfd_spawn(&pidfd, argp[0], &fa, &attr, argp.data(), environ);
    posix_spawn_file_actions_destroy(&fa);
    posix_spawnattr_destroy(&attr);
    close(child);
    close(logp[1]);
    if (err != 0) {
        close(sv[0]);
        close(logp[0]);
        return s;
    }
    fcntl(sv[0], F_SETFL, fcntl(sv[0], F_GETFL) | O_NONBLOCK);
    fcntl(logp[0], F_SETFL, fcntl(logp[0], F_GETFL) | O_NONBLOCK);
    s.pidfd = pidfd;
    s.sock = sv[0];
    s.log = logp[0];
    return s;
}

} // namespace Launch

namespace Reaper {

// The syscall itself: glibc's wrapper is not declared for C++ everywhere.
void kill(int pidfd)
{
    syscall(SYS_pidfd_send_signal, pidfd, SIGKILL, nullptr, 0);
}

void adopt(int pidfd, int graceMs)
{
    if (pidfd < 0)
        return;
    auto *watch = new QSocketNotifier(pidfd, QSocketNotifier::Read);
    auto *grace = new QTimer(watch);
    grace->setSingleShot(true);
    QObject::connect(grace, &QTimer::timeout, watch, [pidfd] { kill(pidfd); });
    QObject::connect(watch, &QSocketNotifier::activated, watch, [watch, grace, pidfd] {
        siginfo_t info = {};
        if (waitid(P_PIDFD, pidfd, &info, WEXITED | WNOHANG) != 0 || info.si_pid != 0) {
            // The grace timer must never fire on a pidfd number reused.
            grace->stop();
            watch->setEnabled(false);
            close(pidfd);
            watch->deleteLater();
        }
    });
    grace->start(graceMs);
}

} // namespace Reaper
