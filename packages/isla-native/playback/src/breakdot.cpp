// BreakDot: its inputs, the breathing's tick while it shows, and its own opacity and scale.
#include "breakdot.h"

#include <algorithm>
#include <cmath>

namespace {
constexpr int breathMs = 1600;
} // namespace

void BreathTick::updateCurrentTime(int ms)
{
    m_dot->breathe(ms);
}

BreakDot::BreakDot(QQuickItem *parent) : QQuickItem(parent) {}

BreakDot::~BreakDot()
{
    m_tick.stop();
}

void BreakDot::componentComplete()
{
    QQuickItem::componentComplete();
    restart();
    refresh();
}

void BreakDot::itemChange(ItemChange change, const ItemChangeData &data)
{
    QQuickItem::itemChange(change, data);
    if (change == ItemVisibleHasChanged)
        restart();
}

void BreakDot::setClock(PlaybackClock *clock)
{
    if (m_clock == clock)
        return;
    disconnect(m_moved);
    m_clock = clock;
    if (m_clock)
        m_moved = connect(m_clock, &PlaybackClock::breakProgressChanged, this, &BreakDot::refresh);
    emit clockChanged();
    refresh();
}

void BreakDot::setDot(int dot)
{
    if (m_dot == dot)
        return;
    m_dot = dot;
    emit dotChanged();
    refresh();
}

void BreakDot::setLive(bool live)
{
    if (m_live == live)
        return;
    m_live = live;
    emit liveChanged();
    refresh();
}

void BreakDot::setFilling(bool filling)
{
    if (m_filling == filling)
        return;
    m_filling = filling;
    emit fillingChanged();
    refresh();
}

void BreakDot::setRest(qreal rest)
{
    if (m_rest == rest)
        return;
    m_rest = rest;
    emit restChanged();
    refresh();
}

void BreakDot::setBreathing(bool breathing)
{
    if (m_breathing == breathing)
        return;
    m_breathing = breathing;
    emit breathingChanged();
    restart();
    refresh();
}

void BreakDot::setStill(bool still)
{
    if (m_still == still)
        return;
    m_still = still;
    emit stillChanged();
    restart();
    refresh();
}

// Runs while breathing shows, from its first frame each time it starts,
// as the NumberAnimation it replaces did; stopped, the phase holds.
void BreakDot::restart()
{
    const bool run = isComponentComplete() && m_breathing && isVisible() && !m_still;
    if (run && m_tick.state() != QAbstractAnimation::Running)
        m_tick.start();
    else if (!run)
        m_tick.stop();
}

void BreakDot::breathe(int ms)
{
    m_phase = double(ms % breathMs) / breathMs;
    refresh();
}

void BreakDot::refresh()
{
    if (!isComponentComplete())
        return;
    const double progress = m_live && m_clock ? m_clock->breakProgress() : 0;
    const double lit = m_filling ? m_rest + std::max(0.0, std::min(1.0, progress * 3 - m_dot)) * (1 - m_rest) : m_rest;
    const bool pulsing = m_breathing && !m_still;
    const double wave = 0.5 - 0.5 * std::cos(2 * M_PI * (m_phase - m_dot * 0.125 + 1));
    setOpacity(lit * (pulsing ? 0.35 + 0.65 * wave : 1));
    setScale(pulsing ? 0.85 + 0.25 * wave : 1);
}
