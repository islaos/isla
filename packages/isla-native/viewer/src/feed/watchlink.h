// WatchLink: one Watch player (a video, or an animated picture, with its controls and sound), its packets checked by WatchIntake and its frames into a FrameFeed.
#pragma once

#include <QtCore/qobject.h>
#include <QtCore/qsize.h>
#include <QtCore/qtimer.h>

#include <optional>

#include "framefeed.h"
#include "intake.h"
#include "playerprocess.h"
#include "videofile.h"

// Ends `player` the way every viewer item does: Quit, then its socket
// closes and Reaper waits for it.
void quitPlayer(PlayerPtr &player);

// The player prerolls (its first frame, then it waits); `playing` sends
// Play, later Pause and Resume. Speed, loop, seeks and the audio delay are
// kept and sent once the player's Ready allows Control. A dmabuf set that
// does not import asks for the memfd once; a player that shows nothing in
// 15 s is "timeout". Destroying the link quits the player. GUI thread.
class WatchLink : public QObject
{
    Q_OBJECT

public:
    struct Options
    {
        QSize box;          // device pixels, within 7680x4320
        int minor = 0;      // the render node
        qint64 startUs = 0; // where it starts
        bool loop = false;
        bool picture = false; // an animated picture (for error names)
    };

    WatchLink(FrameFeed *feed, const QString &tag, QObject *parent = nullptr);
    ~WatchLink() override;

    // Opens the player on `file`, with `pipe` (a pipe's write end, or -1:
    // no sound) passed beside it; neither is taken. False when no player
    // started.
    bool start(const VideoFile &file, const Options &options, int pipe);
    // Ends the player; with `trim` the frame on screen stays alone.
    void quit(bool trim);
    QSize box() const { return m_options.box; }
    bool running() const { return bool(m_player); }

    void setPlaying(bool playing);
    void setSpeed(quint32 permille);
    void setLoop(bool loop);
    void setAudioDelay(qint64 us);
    void seek(qint64 us);
    // Resume after the end (a Seek first): the player waits there.
    void replay();

signals:
    void ready(const wallproto::Packet &p);
    void position(quint32 state, qint64 timeUs);
    // An Error from the player, or "timeout": final for this source.
    void failed(const QString &error, const QString &limit);
    // It ended without being asked (a crash, or a protocol breach).
    void crashed();

private:
    void onPacket(const wallproto::Packet &p, FdList &fds);
    void onReady(const wallproto::Packet &p);
    void onBuffers(const wallproto::Packet &p, FdList &fds);
    void onFrame(const wallproto::Packet &p, FdList &fds);
    void onDelivered();
    void onImportFailed(quint64 gen);
    void control(wallproto::ControlCode code, quint32 index, qint64 timeUs);
    void sendPending();
    void breach(const char *why);

    FrameFeed *m_feed;
    QString m_tag;
    Options m_options;
    PlayerPtr m_player;
    std::optional<wallproto::WatchIntake> m_intake;
    QTimer m_firstFrame;
    bool m_ready = false, m_prerolled = false, m_sentPlay = false, m_fellBack = false;
    bool m_playing = false, m_loop = false;
    quint32 m_speed = 1000;
    qint64 m_delayUs = 0;
    std::optional<qint64> m_seekUs;
    // What the player has been told, so only changes go out.
    quint32 m_sentSpeed = 1000;
    bool m_sentLoop = false, m_sentPaused = false;
    qint64 m_sentDelayUs = 0;
};
