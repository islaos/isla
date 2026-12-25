// Scope: the asynchronous probe of the player's systemd scope, its answer, the waiters for the first answer, and the retry backoff.
#include "scope.h"

#include <QtCore/qdebug.h>
#include <QtCore/qelapsedtimer.h>
#include <QtCore/qfileinfo.h>
#include <QtCore/qpointer.h>
#include <QtCore/qprocess.h>
#include <QtCore/qstandardpaths.h>
#include <QtCore/qtimer.h>

#include <vector>

namespace {

const QStringList kArgs = {QStringLiteral("--user"),  QStringLiteral("--scope"),
                           QStringLiteral("--quiet"), QStringLiteral("--collect"),
                           QStringLiteral("-p"),      QStringLiteral("MemoryMax=1G"),
                           QStringLiteral("-p"),      QStringLiteral("MemorySwapMax=0"),
                           QStringLiteral("-p"),      QStringLiteral("CPUQuota=200%"),
                           QStringLiteral("-p"),      QStringLiteral("TasksMax=64"),
                           QStringLiteral("--")};
constexpr qint64 kFirstRetryMs = 60 * 1000;
constexpr qint64 kLastRetryMs = 15 * 60 * 1000;
constexpr int kProbeMs = 3000;

struct State
{
    bool decided = false;
    bool running = false;
    // Never probed: an isla-sandbox or no user manager.
    bool never = false;
    QString run; // systemd-run, while the scope works
    QElapsedTimer since;
    qint64 retryMs = kFirstRetryMs;
    std::vector<std::pair<QPointer<QObject>, std::function<void()>>> waiters;
};

State &state()
{
    static State s;
    return s;
}

void answer(const QString &run, const char *why)
{
    State &s = state();
    s.running = false;
    s.run = run;
    s.since.start();
    if (!why)
        s.retryMs = kFirstRetryMs;
    else if (s.decided)
        s.retryMs = std::min(s.retryMs * 2, kLastRetryMs);
    if (why)
        qWarning("isla: the wallpaper player runs WITHOUT its memory and CPU limits (%s): bubblewrap and seccomp only",
                 why);
    s.decided = true;
    auto waiters = std::move(s.waiters);
    s.waiters.clear();
    for (auto &[context, then] : waiters)
        if (context)
            then();
}

void probe()
{
    State &s = state();
    const QString run = QStandardPaths::findExecutable(QStringLiteral("systemd-run"));
    if (qEnvironmentVariableIsSet("ISLA_SANDBOX_OWNED") || run.isEmpty()
        || !QFileInfo::exists(qEnvironmentVariable("XDG_RUNTIME_DIR") + QStringLiteral("/systemd/private"))) {
        s.never = true;
        s.running = true;
        // Answered from the event loop, never inside the caller's call.
        const char *why = qEnvironmentVariableIsSet("ISLA_SANDBOX_OWNED") ? "isla-sandbox has no user manager"
                                                                          : "no systemd user manager";
        QTimer::singleShot(0, [why] { answer({}, why); });
        return;
    }
    s.running = true;
    auto *p = new QProcess;
    p->setStandardOutputFile(QProcess::nullDevice());
    p->setStandardErrorFile(QProcess::nullDevice());
    auto *limit = new QTimer(p);
    limit->setSingleShot(true);
    QObject::connect(limit, &QTimer::timeout, p, [p] { p->kill(); });
    QObject::connect(p, &QProcess::finished, p, [p, run](int code, QProcess::ExitStatus status) {
        const bool ok = status == QProcess::NormalExit && code == 0;
        p->deleteLater();
        answer(ok ? run : QString(), ok ? nullptr : "systemd-run could not create the scope");
    });
    QObject::connect(p, &QProcess::errorOccurred, p, [p](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart) {
            p->deleteLater();
            answer({}, "systemd-run did not start");
        }
    });
    limit->start(kProbeMs);
    p->start(run, kArgs + QStringList{QStringLiteral("true")});
}

} // namespace

namespace Scope {

bool whenDecided(QObject *context, const std::function<void()> &then)
{
    State &s = state();
    if (s.decided)
        return true;
    s.waiters.emplace_back(context, then);
    if (!s.running)
        probe();
    return false;
}

QStringList prefix()
{
    State &s = state();
    if (s.decided && s.run.isEmpty() && !s.never && !s.running && s.since.elapsed() >= s.retryMs)
        probe();
    return s.run.isEmpty() ? QStringList() : QStringList{s.run} + kArgs;
}

} // namespace Scope
