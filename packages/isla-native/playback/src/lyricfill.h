// LyricFill: one word's sung part, a clip whose width follows the lyric clock in C++ with no binding evaluated per frame.
#pragma once

#include "playbackclock.h"

#include <QtCore/qpointer.h>
#include <QtQuick/qquickitem.h>

// Word `word` of line `line` of `clock`'s timeline, at the clock's
// position while `live`, else at `atMs` (a preview). Its width is
// round(fullWidth * fill), it shows only while fill > 0, and `sung` is
// fill >= 1 (the dim word under it hides then); `still` (reduced motion)
// holds the fill at 1. Clips its children: the word in ink.
class LyricFill : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(PlaybackClock *clock READ clock WRITE setClock NOTIFY clockChanged)
    Q_PROPERTY(int line READ line WRITE setLine NOTIFY lineChanged)
    Q_PROPERTY(int word READ word WRITE setWord NOTIFY wordChanged)
    Q_PROPERTY(bool live READ live WRITE setLive NOTIFY liveChanged)
    Q_PROPERTY(qreal atMs READ atMs WRITE setAtMs NOTIFY atMsChanged)
    Q_PROPERTY(bool still READ still WRITE setStill NOTIFY stillChanged)
    Q_PROPERTY(qreal fullWidth READ fullWidth WRITE setFullWidth NOTIFY fullWidthChanged)
    Q_PROPERTY(bool sung READ sung NOTIFY sungChanged)

public:
    explicit LyricFill(QQuickItem *parent = nullptr);

    PlaybackClock *clock() const { return m_clock; }
    int line() const { return m_line; }
    int word() const { return m_word; }
    bool live() const { return m_live; }
    qreal atMs() const { return m_atMs; }
    bool still() const { return m_still; }
    qreal fullWidth() const { return m_fullWidth; }
    bool sung() const { return m_sung; }
    void setClock(PlaybackClock *clock);
    void setLine(int line);
    void setWord(int word);
    void setLive(bool live);
    void setAtMs(qreal ms);
    void setStill(bool still);
    void setFullWidth(qreal width);

signals:
    void clockChanged();
    void lineChanged();
    void wordChanged();
    void liveChanged();
    void atMsChanged();
    void stillChanged();
    void fullWidthChanged();
    void sungChanged();

protected:
    void componentComplete() override;

private:
    void follow();
    void refresh();

    QPointer<PlaybackClock> m_clock;
    QMetaObject::Connection m_moved;
    int m_line = -1;
    int m_word = -1;
    qreal m_atMs = 0;
    qreal m_fullWidth = 0;
    bool m_live = true;
    bool m_still = false;
    bool m_sung = false;
};
