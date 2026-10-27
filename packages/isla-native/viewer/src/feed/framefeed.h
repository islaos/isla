// FrameFeed: an item's frames on their way from its players to its VideoNode: the buffer sets, the newest frame once its fences signal, and the render pass's report back.
#pragma once

#include <QtCore/qmutex.h>
#include <QtCore/qobject.h>
#include <QtCore/qsize.h>

#include <memory>

#include "fencewait.h"
#include "videonode.h"

class QQuickItem;
class QQuickWindow;

// One feed per item, for every player it runs in turn (a View, then a
// Watch; or a Watch, then the one restarted at a new size): each set
// gets a generation, the newest set's frames show, older sets go once a
// newer frame is on screen, so the picture never blanks between players.
// GUI thread, but paint(), which the item's updatePaintNode calls.
class FrameFeed : public QObject
{
    Q_OBJECT

public:
    explicit FrameFeed(QQuickItem *item);
    ~FrameFeed() override;

    // A checked Buffers with its fds (taken), of the player on `channel`.
    void addSet(const Layout &layout, FdList &fds, ChannelPtr channel);
    // A checked Frame of the newest set; takes `fence` (-1 for none). It
    // goes to the render thread once its render is done (FenceWait); one
    // still waiting is replaced and its buffer given back.
    void addFrame(quint32 index, qint64 timeUs, int fence);
    // The player ends: a set not imported yet never will be; with `trim`
    // its sets keep only the buffer on screen.
    void stop(bool trim);
    // The dmabufs did not import and Isla asked for a memfd: the frames
    // of the dmabufs on their way are dropped.
    void fellBack();
    // A new source: nothing shows until its first frame.
    void clear();

    quint64 lastGen() const { return m_lastGen; }
    int minor() const { return m_minor; }
    bool shown() const { return m_shown; }

    // Render thread. `scale` is device pixels per item unit: a picture
    // drawn above twice its buffer's size, or at exactly its size (one
    // texel per device pixel), samples nearest (crisp pixels), else
    // linear; 0 always linear. The frame is fitted in `bounds`
    // (aspect kept, centred).
    QSGNode *paint(QSGNode *old, QQuickWindow *window, const QRectF &bounds, qreal scale);
    // The texture `paint` returned shows, or null.
    static QSGTexture *textureOf(QSGNode *node);

signals:
    // A frame of the newest set went to the render thread.
    void delivered(qint64 timeUs);
    // The first frame since clear() is on screen.
    void firstShown();
    // Set `gen` did not import (the caller asks for a memfd or gives up).
    void importFailed(quint64 gen);
    // The render node, once known.
    void minorKnown();
    // Qt Quick is not on OpenGL: nothing can show.
    void notGl();

private:
    void deliver(quint32 index, qint64 timeUs);
    void release(quint32 index);
    void onReport(const RenderReport &r);

    QQuickItem *m_item;
    ChannelPtr m_channel;
    bool m_memfd = false;
    FdList m_dmabufs;
    std::unique_ptr<FenceWait> m_wait;
    quint32 m_waitIndex = 0;
    quint64 m_gen = 0, m_lastGen = 0, m_epoch = 0;
    int m_minor = 0;
    bool m_shown = false;

    QMutex m_lock;
    Handoff m_handoff;
};
