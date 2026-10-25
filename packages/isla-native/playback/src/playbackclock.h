// PlaybackClock: Spotify's interpolated position and the playing track's lyric timeline, stepped in C++ each frame so no JavaScript runs per frame.
#pragma once

#include "timeline.h"

#include <QtCore/qabstractanimation.h>
#include <QtCore/qobject.h>
#include <QtQml/qjsvalue.h>
#include <QtQml/qqml.h>

class PlaybackClock;

// One tick per frame of Qt's animation clock (QUnifiedTimer), the one
// FrameAnimation runs on: an animation that never ends.
class PlaybackTick : public QAbstractAnimation
{
public:
    explicit PlaybackTick(PlaybackClock *clock) : m_clock(clock) {}
    int duration() const override { return -1; }

protected:
    void updateCurrentTime(int) override;

private:
    PlaybackClock *m_clock;
};

// The position is the polled one (`baseMs`, taken at `stampMs`) moved on
// by the wall clock while `playing`, clamped to `durationMs`, 0 without
// `hasTrack`; it moves only while `running` (polling, playing, online),
// and a new `stampMs` also sets the clock, as pinning a position does.
// The lyrics add `offsetMs`. Each step updates the properties below, each
// notified only when it changes, and emits moved(), which the module's
// items (ProgressEdge, LyricFill, BreakDot) follow in C++. `fraction`
// changes every frame: binding to it runs JavaScript per frame, so only a
// rarely taken branch may read it.
class PlaybackClock : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(qreal baseMs READ baseMs WRITE setBaseMs NOTIFY baseMsChanged)
    Q_PROPERTY(qreal stampMs READ stampMs WRITE setStampMs NOTIFY stampMsChanged)
    Q_PROPERTY(bool playing READ playing WRITE setPlaying NOTIFY playingChanged)
    Q_PROPERTY(bool hasTrack READ hasTrack WRITE setHasTrack NOTIFY hasTrackChanged)
    Q_PROPERTY(qreal durationMs READ durationMs WRITE setDurationMs NOTIFY durationMsChanged)
    Q_PROPERTY(qreal offsetMs READ offsetMs WRITE setOffsetMs NOTIFY offsetMsChanged)
    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    // 0..1 of the track played.
    Q_PROPERTY(qreal fraction READ fraction NOTIFY fractionChanged)
    // Whole seconds played and left.
    Q_PROPERTY(int elapsedSec READ elapsedSec NOTIFY elapsedSecChanged)
    Q_PROPERTY(int remainingSec READ remainingSec NOTIFY remainingSecChanged)
    // The lyric line playing, -1 before the first or without timed lyrics.
    Q_PROPERTY(int currentLine READ currentLine NOTIFY currentLineChanged)
    // 0..1 through the current line while it is a break, else 0.
    Q_PROPERTY(qreal breakProgress READ breakProgress NOTIFY breakProgressChanged)
    // Time left before the first line, in whole seconds (as ms).
    Q_PROPERTY(qreal untilFirstMs READ untilFirstMs NOTIFY untilFirstMsChanged)

public:
    explicit PlaybackClock(QObject *parent = nullptr);
    ~PlaybackClock() override;

    qreal baseMs() const { return m_base; }
    qreal stampMs() const { return m_stamp; }
    bool playing() const { return m_playing; }
    bool hasTrack() const { return m_hasTrack; }
    qreal durationMs() const { return m_duration; }
    qreal offsetMs() const { return m_offset; }
    bool running() const { return m_running; }
    qreal fraction() const { return m_fraction; }
    int elapsedSec() const { return m_elapsed; }
    int remainingSec() const { return m_remaining; }
    int currentLine() const { return m_line; }
    qreal breakProgress() const { return m_break; }
    qreal untilFirstMs() const { return m_untilFirst; }
    void setBaseMs(qreal ms);
    void setStampMs(qreal ms);
    void setPlaying(bool playing);
    void setHasTrack(bool hasTrack);
    void setDurationMs(qreal ms);
    void setOffsetMs(qreal ms);
    void setRunning(bool running);

    // The position as of the last step, for a one-off read (a seek by).
    Q_INVOKABLE double progressMs() const { return m_progress; }
    // ended() fires once when a step reaches the track's end; rearm() (a
    // fresh state) lets it fire again.
    Q_INVOKABLE void rearm() { m_endArmed = true; }

    // Parses a Lyricsfile (`lyricsfile`) or LRC as the track's timeline;
    // true when it is usable (a Lyricsfile with word timing, an LRC with
    // lines), else the timeline is left empty.
    Q_INVOKABLE bool load(const QString &text, bool lyricsfile);
    Q_INVOKABLE void clear();
    // The timeline as [{ t, text, words: [{ t, e, text, gap }] | null }].
    Q_INVOKABLE QJSValue lines() const;
    Q_INVOKABLE int lineAt(qreal ms) const { return m_timeline.lineAt(ms); }

    const Timeline &timeline() const { return m_timeline; }
    // position + offset, the lyrics clock, read in C++ only.
    double lyricsMs() const { return m_progress + m_offset; }
    void tick();

signals:
    void baseMsChanged();
    void stampMsChanged();
    void playingChanged();
    void hasTrackChanged();
    void durationMsChanged();
    void offsetMsChanged();
    void runningChanged();
    void fractionChanged();
    void elapsedSecChanged();
    void remainingSecChanged();
    void currentLineChanged();
    void breakProgressChanged();
    void untilFirstMsChanged();
    void ended();
    // The position or the timeline changed.
    void moved();

private:
    void update();
    void updateLyrics();
    void setReal(qreal &field, qreal value, void (PlaybackClock::*changed)());
    void setFlag(bool &field, bool value, void (PlaybackClock::*changed)());

    PlaybackTick m_tick{this};
    Timeline m_timeline;
    double m_base = 0;
    double m_stamp = 0;
    double m_now = 0;
    double m_duration = 0;
    double m_offset = 0;
    double m_progress = 0;
    double m_fraction = 0;
    double m_break = 0;
    double m_untilFirst = 0;
    int m_elapsed = 0;
    int m_remaining = 0;
    int m_line = -1;
    bool m_playing = false;
    bool m_hasTrack = false;
    bool m_running = false;
    bool m_endArmed = true;
};
