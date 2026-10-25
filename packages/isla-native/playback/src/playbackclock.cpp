// PlaybackClock: the inputs, the per frame step, loading a lyric timeline and handing its lines to QML once per track.
#include "playbackclock.h"

#include <QtCore/qdatetime.h>
#include <QtQml/qjsengine.h>

#include <algorithm>
#include <cmath>

namespace {

double jsClamp(double lo, double hi, double x)
{
    if (std::isnan(lo) || std::isnan(hi) || std::isnan(x))
        return std::nan("");
    return std::max(lo, std::min(hi, x));
}

// Whole seconds in `ms`, never below 0 (format.js formatTime's count).
int seconds(double ms)
{
    return std::isnan(ms) ? 0 : int(std::max(0.0, std::floor(ms / 1000)));
}

} // namespace

void PlaybackTick::updateCurrentTime(int)
{
    m_clock->tick();
}

PlaybackClock::PlaybackClock(QObject *parent) : QObject(parent), m_now(double(QDateTime::currentMSecsSinceEpoch())) {}

PlaybackClock::~PlaybackClock()
{
    m_tick.stop();
}

void PlaybackClock::setReal(qreal &field, qreal value, void (PlaybackClock::*changed)())
{
    if (field == value)
        return;
    field = value;
    emit(this->*changed)();
    update();
}

void PlaybackClock::setFlag(bool &field, bool value, void (PlaybackClock::*changed)())
{
    if (field == value)
        return;
    field = value;
    emit(this->*changed)();
    update();
}

void PlaybackClock::setBaseMs(qreal ms)
{
    setReal(m_base, ms, &PlaybackClock::baseMsChanged);
}

void PlaybackClock::setStampMs(qreal ms)
{
    if (m_stamp == ms)
        return;
    m_now = ms;
    setReal(m_stamp, ms, &PlaybackClock::stampMsChanged);
}

void PlaybackClock::setDurationMs(qreal ms)
{
    setReal(m_duration, ms, &PlaybackClock::durationMsChanged);
}

void PlaybackClock::setOffsetMs(qreal ms)
{
    setReal(m_offset, ms, &PlaybackClock::offsetMsChanged);
}

void PlaybackClock::setPlaying(bool playing)
{
    setFlag(m_playing, playing, &PlaybackClock::playingChanged);
}

void PlaybackClock::setHasTrack(bool hasTrack)
{
    setFlag(m_hasTrack, hasTrack, &PlaybackClock::hasTrackChanged);
}

void PlaybackClock::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    if (running)
        m_tick.start();
    else
        m_tick.stop();
    emit runningChanged();
}

// A frame: the wall clock moves the position on, and the track's end asks
// for the next state once.
void PlaybackClock::tick()
{
    m_now = double(QDateTime::currentMSecsSinceEpoch());
    update();
    if (m_endArmed && m_hasTrack && m_progress >= m_duration) {
        m_endArmed = false;
        emit ended();
    }
}

void PlaybackClock::update()
{
    m_progress = m_hasTrack ? jsClamp(0, m_duration, m_base + (m_playing ? m_now - m_stamp : 0)) : 0;
    const double fraction = m_duration > 0 ? jsClamp(0, 1, m_progress / m_duration) : 0;
    const int elapsed = seconds(m_progress);
    const int remaining = seconds((m_hasTrack ? m_duration : 0) - m_progress);
    if (fraction != m_fraction) {
        m_fraction = fraction;
        emit fractionChanged();
    }
    if (elapsed != m_elapsed) {
        m_elapsed = elapsed;
        emit elapsedSecChanged();
    }
    if (remaining != m_remaining) {
        m_remaining = remaining;
        emit remainingSecChanged();
    }
    updateLyrics();
    emit moved();
}

void PlaybackClock::updateLyrics()
{
    const double at = lyricsMs();
    const int line = m_timeline.lineAt(at);
    const bool isBreak = line >= 0 && m_timeline.lineText[line].isEmpty();
    const double brk = isBreak ? m_timeline.lineProgress(line, at) : 0;
    const double first = m_timeline.size() > 0 ? seconds(m_timeline.lineT[0] - at) * 1000.0 : 0;
    if (line != m_line) {
        m_line = line;
        emit currentLineChanged();
    }
    if (brk != m_break) {
        m_break = brk;
        emit breakProgressChanged();
    }
    if (first != m_untilFirst) {
        m_untilFirst = first;
        emit untilFirstMsChanged();
    }
}

bool PlaybackClock::load(const QString &text, bool lyricsfile)
{
    m_timeline = lyricsfile ? Timeline::fromLyricsfile(text) : Timeline::fromLrc(text);
    const bool usable = lyricsfile ? m_timeline.hasWords() : m_timeline.size() > 0;
    if (!usable)
        m_timeline = Timeline();
    update();
    return usable;
}

void PlaybackClock::clear()
{
    if (m_timeline.size() == 0)
        return;
    m_timeline = Timeline();
    update();
}

QJSValue PlaybackClock::lines() const
{
    QJSEngine *engine = qjsEngine(this);
    if (!engine)
        return QJSValue();
    const Timeline &tl = m_timeline;
    QJSValue out = engine->newArray(uint(tl.size()));
    for (int i = 0; i < tl.size(); ++i) {
        QJSValue line = engine->newObject();
        line.setProperty(QStringLiteral("t"), tl.lineT[i]);
        line.setProperty(QStringLiteral("text"), tl.lineText[i]);
        QJSValue words(QJSValue::NullValue);
        if (tl.wordCount(i) > 0) {
            words = engine->newArray(uint(tl.wordCount(i)));
            for (int k = 0; k < tl.wordCount(i); ++k) {
                const int w = tl.wordFrom[i] + k;
                QJSValue word = engine->newObject();
                word.setProperty(QStringLiteral("t"), tl.wordT[w]);
                word.setProperty(QStringLiteral("e"), tl.wordE[w]);
                word.setProperty(QStringLiteral("text"), tl.wordText[w]);
                word.setProperty(QStringLiteral("gap"), bool(tl.wordGap[w]));
                words.setProperty(quint32(k), word);
            }
        }
        line.setProperty(QStringLiteral("words"), words);
        out.setProperty(quint32(i), line);
    }
    return out;
}
