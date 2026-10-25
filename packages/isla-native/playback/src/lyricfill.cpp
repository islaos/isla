// LyricFill: its inputs, following the clock's moved() and setting its own width, visibility and `sung`.
#include "lyricfill.h"

#include "jstext.h"

#include <cmath>

LyricFill::LyricFill(QQuickItem *parent) : QQuickItem(parent)
{
    setClip(true);
}

void LyricFill::componentComplete()
{
    QQuickItem::componentComplete();
    refresh();
}

void LyricFill::setClock(PlaybackClock *clock)
{
    if (m_clock == clock)
        return;
    m_clock = clock;
    follow();
    emit clockChanged();
    refresh();
}

// Every moved() refreshes: the clock steps once per frame while it runs,
// and a new timeline moves preview words too.
void LyricFill::follow()
{
    disconnect(m_moved);
    if (m_clock)
        m_moved = connect(m_clock, &PlaybackClock::moved, this, &LyricFill::refresh);
}

void LyricFill::setLine(int line)
{
    if (m_line == line)
        return;
    m_line = line;
    emit lineChanged();
    refresh();
}

void LyricFill::setWord(int word)
{
    if (m_word == word)
        return;
    m_word = word;
    emit wordChanged();
    refresh();
}

void LyricFill::setLive(bool live)
{
    if (m_live == live)
        return;
    m_live = live;
    emit liveChanged();
    refresh();
}

void LyricFill::setAtMs(qreal ms)
{
    if (m_atMs == ms)
        return;
    m_atMs = ms;
    emit atMsChanged();
    refresh();
}

void LyricFill::setStill(bool still)
{
    if (m_still == still)
        return;
    m_still = still;
    emit stillChanged();
    refresh();
}

void LyricFill::setFullWidth(qreal width)
{
    if (m_fullWidth == width)
        return;
    m_fullWidth = width;
    emit fullWidthChanged();
    refresh();
}

// The JavaScript it replaces: width Math.round(fullWidth * fill), visible
// fill > 0, the dim word visible fill < 1 (a NaN fill hides both).
void LyricFill::refresh()
{
    if (!isComponentComplete())
        return;
    double fill = 0;
    if (m_still)
        fill = 1;
    else if (m_clock)
        fill = m_clock->timeline().fill(m_line, m_word, m_live ? m_clock->lyricsMs() : m_atMs);
    const double width = jstext::round(m_fullWidth * fill);
    setWidth(std::isnan(width) ? 0 : width);
    setVisible(fill > 0);
    const bool sung = !(fill < 1);
    if (sung != m_sung) {
        m_sung = sung;
        emit sungChanged();
    }
}
