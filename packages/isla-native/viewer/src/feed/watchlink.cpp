// WatchLink: the Watch player's Open, its end, and the controls kept until the player may take them and then sent as they change.
#include "watchlink.h"

#include <QtCore/qdebug.h>

#include <algorithm>

void quitPlayer(PlayerPtr &player)
{
    if (!player)
        return;
    player->send(wallproto::make(wallproto::Quit));
    player.reset();
}

WatchLink::WatchLink(FrameFeed *feed, const QString &tag, QObject *parent) : QObject(parent), m_feed(feed), m_tag(tag)
{
    m_firstFrame.setSingleShot(true);
    m_firstFrame.setInterval(15000);
    connect(&m_firstFrame, &QTimer::timeout, this, [this] {
        if (m_player)
            m_player->kill();
        quit(true);
        emit failed(QStringLiteral("timeout"), {});
    });
}

WatchLink::~WatchLink()
{
    quit(true);
}

bool WatchLink::start(const VideoFile &file, const Options &options, int pipe)
{
    quit(true);
    m_options = options;
    m_player = PlayerProcess::start(
        options.minor, m_tag, [this](const wallproto::Packet &p, FdList &fds) { onPacket(p, fds); },
        [this](bool malformed) {
            if (malformed)
                qWarning().noquote() << "isla: viewer player (" + m_tag + ") misbehaved";
            quit(true);
            emit crashed();
        });
    if (!m_player)
        return false;
    wallproto::Packet open = wallproto::make(wallproto::Open);
    open.mode = wallproto::ModeWatch;
    open.decoder = wallproto::DecoderAuto;
    open.width = quint32(options.box.width());
    open.height = quint32(options.box.height());
    open.device = quint32(options.minor);
    open.flags
        = wallproto::kFlagPreroll | (pipe >= 0 ? wallproto::kFlagAudio : 0) | (m_loop ? wallproto::kFlagLoop : 0);
    open.timeUs = std::clamp<qint64>(options.startUs, 0, wallproto::kMaxTimeUs);
    const int fds[2] = {file.fd(), pipe};
    m_player->send(open, fds, pipe >= 0 ? 2 : 1);
    m_intake.emplace(open.width, open.height);
    m_ready = m_prerolled = m_sentPlay = m_fellBack = m_sentPaused = false;
    m_sentLoop = m_loop;
    m_sentSpeed = 1000;
    m_sentDelayUs = 0;
    m_seekUs.reset();
    connect(m_feed, &FrameFeed::delivered, this, &WatchLink::onDelivered);
    connect(m_feed, &FrameFeed::importFailed, this, &WatchLink::onImportFailed);
    m_firstFrame.start();
    return true;
}

void WatchLink::quit(bool trim)
{
    if (!m_player)
        return;
    disconnect(m_feed, nullptr, this, nullptr);
    m_firstFrame.stop();
    quitPlayer(m_player);
    m_intake.reset();
    m_feed->stop(trim);
}

void WatchLink::setPlaying(bool playing)
{
    m_playing = playing;
    sendPending();
}

void WatchLink::setSpeed(quint32 permille)
{
    m_speed = std::clamp<quint32>(permille, wallproto::kMinSpeed, wallproto::kMaxSpeed);
    sendPending();
}

void WatchLink::setLoop(bool loop)
{
    m_loop = loop;
    sendPending();
}

void WatchLink::setAudioDelay(qint64 us)
{
    m_delayUs = std::clamp<qint64>(us, -wallproto::kMaxAudioDelayUs, wallproto::kMaxAudioDelayUs);
    sendPending();
}

void WatchLink::seek(qint64 us)
{
    m_seekUs = std::clamp<qint64>(us, 0, wallproto::kMaxTimeUs);
    sendPending();
}

void WatchLink::replay()
{
    sendPending();
    if (m_player && m_sentPlay && m_playing) {
        m_sentPaused = false;
        control(wallproto::ControlResume, 0, 0);
    }
}

void WatchLink::control(wallproto::ControlCode code, quint32 index, qint64 timeUs)
{
    wallproto::Packet p = wallproto::make(wallproto::Control);
    p.code = code;
    p.index = index;
    p.timeUs = timeUs;
    m_player->send(p);
}

// Control only after Ready; Play only after the preroll; Pause and Resume
// only after Play.
void WatchLink::sendPending()
{
    if (!m_player || !m_ready)
        return;
    if (m_speed != m_sentSpeed)
        control(wallproto::ControlSpeed, m_sentSpeed = m_speed, 0);
    if (m_loop != m_sentLoop)
        control(wallproto::ControlLoop, (m_sentLoop = m_loop) ? 1 : 0, 0);
    if (m_delayUs != m_sentDelayUs)
        control(wallproto::ControlAudioDelay, 0, m_sentDelayUs = m_delayUs);
    if (m_seekUs) {
        control(wallproto::ControlSeek, 0, *m_seekUs);
        m_seekUs.reset();
    }
    if (!m_prerolled)
        return;
    if (!m_sentPlay && m_playing) {
        m_sentPlay = m_player->send(wallproto::make(wallproto::Play));
        m_sentPaused = false;
    } else if (m_sentPlay && m_sentPaused == m_playing) {
        m_sentPaused = !m_playing;
        control(m_playing ? wallproto::ControlResume : wallproto::ControlPause, 0, 0);
    }
}
