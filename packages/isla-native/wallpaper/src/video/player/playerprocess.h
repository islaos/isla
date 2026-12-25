// PlayerProcess: one running isla-wallpaper-player: its packets checked as they arrive, its stderr logged a few lines at most, and its end.
#pragma once

#include <QtCore/qobject.h>

#include <functional>
#include <memory>

#include "fdlist.h"
#include "wallproto.h"

class QSocketNotifier;
class PlayerProcess;

// Stops the player at once (stop()) and frees the object after the event
// it may be inside of: owners reset their pointer from the callbacks too.
struct PlayerDeleter
{
    void operator()(PlayerProcess *p) const;
};
using PlayerPtr = std::unique_ptr<PlayerProcess, PlayerDeleter>;

// Every packet passes wallproto::checkForIsla before `onPacket` sees it; a
// malformed one kills the player and ends it (`onEnd(true)`). The socket
// closing (the player exited, crashed or was killed) is `onEnd(false)`.
// stop() closes the socket (the player exits on EOF) and hands the process
// to Reaper. GUI thread.
class PlayerProcess : public QObject
{
    Q_OBJECT

public:
    using OnPacket = std::function<void(const wallproto::Packet &, FdList &)>;
    using OnEnd = std::function<void(bool malformed)>;

    // `tag` names it in the log ("wallpaper", "preview", "check"). Null
    // when it could not start.
    static PlayerPtr start(int renderMinor, const QString &tag, OnPacket onPacket, OnEnd onEnd);
    ~PlayerProcess() override;

    ChannelPtr channel() const { return m_channel; }
    // Whether it runs inside the systemd scope's caps (Scope).
    bool limited() const { return m_limited; }
    bool send(const wallproto::Packet &p, const int *fds = nullptr, int count = 0)
    {
        return m_channel->send(p, fds, count);
    }
    // No more callbacks; the socket closed and the process reaped later.
    void stop();
    // SIGKILL now (a protocol breach), with a warning; onEnd follows.
    void kill();

private:
    PlayerProcess(int pidfd, int sock, int log, const QString &tag, OnPacket onPacket, OnEnd onEnd);
    void readPackets();
    void readLog();
    void closeLog();
    void end(bool malformed);

    ChannelPtr m_channel;
    int m_pidfd;
    int m_log;
    QString m_tag;
    OnPacket m_onPacket;
    OnEnd m_onEnd;
    QSocketNotifier *m_sockWatch = nullptr;
    QSocketNotifier *m_logWatch = nullptr;
    QByteArray m_logBuffer;
    int m_logLines = 0;
    qint64 m_logBytes = 0;
    bool m_stopped = false;
    bool m_limited = false;
};
