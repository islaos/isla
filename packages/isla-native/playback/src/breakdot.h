// BreakDot: one dot of a lyric break, lit by thirds of the break and breathing, its opacity and scale set in C++ with no binding per frame.
#pragma once

#include "playbackclock.h"

#include <QtCore/qabstractanimation.h>
#include <QtCore/qpointer.h>
#include <QtQuick/qquickitem.h>

class BreakDot;

// The breathing's clock: an animation that never ends, ticked with every
// QML animation; its time is the breathing's.
class BreathTick : public QAbstractAnimation
{
public:
    explicit BreathTick(BreakDot *dot) : m_dot(dot) {}
    int duration() const override { return -1; }

protected:
    void updateCurrentTime(int ms) override;

private:
    BreakDot *m_dot;
};

// Dot `dot` (0, 1, 2) of a break. Lit: with `filling`, from `rest` to 1
// over its third of the break (the clock's breakProgress while `live`,
// else 0), else `rest`. Breathing (unless `still`, reduced motion): a
// 1.6 s wave, 0.2 s later per dot, from opacity 0.35 and scale 0.85 to 1
// and 1.1, eased like CSS ease-in-out, started over whenever it shows.
// Its opacity is lit times breath, the same pixels as a dot of ink at the
// lit alpha with the breath as its opacity: hold an opaque ink child.
class BreakDot : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(PlaybackClock *clock READ clock WRITE setClock NOTIFY clockChanged)
    Q_PROPERTY(int dot READ dot WRITE setDot NOTIFY dotChanged)
    Q_PROPERTY(bool live READ live WRITE setLive NOTIFY liveChanged)
    Q_PROPERTY(bool filling READ filling WRITE setFilling NOTIFY fillingChanged)
    Q_PROPERTY(qreal rest READ rest WRITE setRest NOTIFY restChanged)
    Q_PROPERTY(bool breathing READ breathing WRITE setBreathing NOTIFY breathingChanged)
    Q_PROPERTY(bool still READ still WRITE setStill NOTIFY stillChanged)

public:
    explicit BreakDot(QQuickItem *parent = nullptr);
    ~BreakDot() override;

    PlaybackClock *clock() const { return m_clock; }
    int dot() const { return m_dot; }
    bool live() const { return m_live; }
    bool filling() const { return m_filling; }
    qreal rest() const { return m_rest; }
    bool breathing() const { return m_breathing; }
    bool still() const { return m_still; }
    void setClock(PlaybackClock *clock);
    void setDot(int dot);
    void setLive(bool live);
    void setFilling(bool filling);
    void setRest(qreal rest);
    void setBreathing(bool breathing);
    void setStill(bool still);
    void breathe(int ms);

signals:
    void clockChanged();
    void dotChanged();
    void liveChanged();
    void fillingChanged();
    void restChanged();
    void breathingChanged();
    void stillChanged();

protected:
    void componentComplete() override;
    void itemChange(ItemChange change, const ItemChangeData &data) override;

private:
    void restart();
    void refresh();

    BreathTick m_tick{this};
    QPointer<PlaybackClock> m_clock;
    QMetaObject::Connection m_moved;
    double m_phase = 0;
    qreal m_rest = 0.34;
    int m_dot = 0;
    bool m_live = false;
    bool m_filling = true;
    bool m_breathing = false;
    bool m_still = false;
};
