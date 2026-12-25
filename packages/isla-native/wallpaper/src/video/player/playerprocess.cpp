// PlayerProcess: spawn through Launch, the socket's packets checked and handed on, stderr logged with control characters dropped, the end, and the hand-off to Reaper.
#include "playerprocess.h"

#include "launch.h"

#include <QtCore/qdebug.h>
#include <QtCore/qpointer.h>
#include <QtCore/qsocketnotifier.h>

#include <csignal>
#include <unistd.h>

namespace {

// A few lines tell why a player failed; more is noise.
constexpr int kMaxLogLines = 20;
// After its socket closes a player has this long to exit before SIGKILL.
constexpr int kGraceMs = 500;
// What one notifier turn handles at most (fair to the rest of the shell).
constexpr int kPacketsPerTurn = 16;
constexpr int kLogBytesPerTurn = 16 * 1024;
constexpr qint64 kMaxLogBytes = 64 * 1024;

// Printable ASCII only: the line may quote a file's metadata.
QString clean(const QByteArray &line)
{
    QString out;
    for (const char c : line)
        if (c >= 0x20 && c < 0x7f)
            out += QLatin1Char(c);
    return out.left(240);
}

} // namespace

void PlayerDeleter::operator()(PlayerProcess *p) const
{
    if (!p)
        return;
    p->stop();
    p->deleteLater();
}

PlayerPtr PlayerProcess::start(int renderMinor, const QString &tag, OnPacket onPacket, OnEnd onEnd)
{
    const Launch::Spawned s = Launch::spawn(renderMinor);
    if (s.pidfd < 0)
        return nullptr;
    PlayerPtr p(new PlayerProcess(s.pidfd, s.sock, s.log, tag, std::move(onPacket), std::move(onEnd)));
    p->m_limited = s.limited;
    return p;
}

PlayerProcess::PlayerProcess(int pidfd, int sock, int log, const QString &tag, OnPacket onPacket, OnEnd onEnd)
    : m_channel(std::make_shared<Channel>(sock)), m_pidfd(pidfd), m_log(log), m_tag(tag),
      m_onPacket(std::move(onPacket)), m_onEnd(std::move(onEnd))
{
    m_sockWatch = new QSocketNotifier(sock, QSocketNotifier::Read, this);
    connect(m_sockWatch, &QSocketNotifier::activated, this, &PlayerProcess::readPackets);
    m_logWatch = new QSocketNotifier(log, QSocketNotifier::Read, this);
    connect(m_logWatch, &QSocketNotifier::activated, this, &PlayerProcess::readLog);
}

PlayerProcess::~PlayerProcess()
{
    stop();
}

void PlayerProcess::stop()
{
    if (m_stopped)
        return;
    m_stopped = true;
    m_sockWatch->setEnabled(false);
    // What it wrote before its last packet (why it gave up) is there now.
    readLog();
    closeLog();
    m_channel->close();
    Reaper::adopt(m_pidfd, kGraceMs);
}

// At most kPacketsPerTurn packets, then back to the event loop: the
// notifier is level triggered and fires again, so a player flooding its
// socket never holds the GUI thread.
void PlayerProcess::readPackets()
{
    QPointer<PlayerProcess> self(this);
    for (int n = 0; n < kPacketsPerTurn && self && !m_stopped; n++) {
        wallproto::Packet p;
        FdList fds;
        const auto got = wallproto::receive(m_channel->fd(), &p, fds.data(), fds.countPtr(), false);
        if (got == wallproto::Received::Again)
            return;
        if (got == wallproto::Received::Packet && wallproto::checkForIsla(p, fds.count())) {
            m_onPacket(p, fds);
            continue;
        }
        const bool malformed = got != wallproto::Received::Closed;
        if (malformed)
            kill();
        end(malformed);
        return;
    }
}

void PlayerProcess::kill()
{
    qWarning().noquote() << "isla: wallpaper player (" + m_tag + ") broke the protocol; killed";
    Reaper::kill(m_pidfd);
}

// At most kLogBytesPerTurn bytes a turn, kMaxLogLines lines or
// kMaxLogBytes bytes in all: then the pipe closes (the player ignores
// SIGPIPE; its writes just fail).
void PlayerProcess::readLog()
{
    char buf[1024];
    for (int total = 0; m_log >= 0 && total < kLogBytesPerTurn;) {
        const ssize_t n = read(m_log, buf, sizeof buf);
        if (n <= 0) {
            if (n == 0)
                closeLog();
            return;
        }
        total += int(n);
        m_logBytes += n;
        m_logBuffer.append(buf, n);
        int nl;
        while (m_log >= 0 && (nl = m_logBuffer.indexOf('\n')) >= 0) {
            const QByteArray line = m_logBuffer.left(nl);
            m_logBuffer.remove(0, nl + 1);
            if (!line.trimmed().isEmpty())
                qInfo().noquote() << "isla-wallpaper-player (" + m_tag + "):" << clean(line);
            if (++m_logLines >= kMaxLogLines)
                closeLog();
        }
        if (m_logBuffer.size() > 4096)
            m_logBuffer.clear();
        // Bytes without newlines count too.
        if (m_logBytes >= kMaxLogBytes)
            closeLog();
    }
}

void PlayerProcess::closeLog()
{
    if (m_log < 0)
        return;
    m_logWatch->setEnabled(false);
    close(m_log);
    m_log = -1;
}

void PlayerProcess::end(bool malformed)
{
    const OnEnd onEnd = m_onEnd;
    stop();
    onEnd(malformed);
}
