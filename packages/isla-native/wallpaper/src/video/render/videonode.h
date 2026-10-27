// VideoNode and Handoff: what the GUI thread queues for the render thread (new buffers, the newest frame, a trim) and the node that shows it and releases buffers after the frame that replaced them.
#pragma once

#include <QtCore/qobject.h>
#include <QtQuick/qsgnode.h>
#include <QtQuick/qsgtexture.h>

#include <map>
#include <memory>
#include <optional>

#include "bufferset.h"

class QQuickWindow;
class QSGSimpleTextureNode;

// Filled on the GUI thread, taken in updatePaintNode (the GUI thread is
// blocked then), under the item's lock.
struct Handoff
{
    struct NewSet
    {
        quint64 gen = 0;
        Layout layout;
        FdList fds;
        ChannelPtr channel;
    };
    // A frame whose render is done (Isla waited for its sync_file).
    struct Frame
    {
        quint64 gen = 0;
        quint32 index = 0;
    };
    std::optional<NewSet> set;
    std::optional<Frame> frame;
    // The player whose newest set is `trimGen` went (paused, or ended):
    // its sets keep only the buffer on screen; 0 for none.
    quint64 trimGen = 0;
    // A new source: the item drops the node, so nothing shows until the
    // first frame.
    bool clear = false;
};

// What the render pass reports back to the GUI thread.
struct RenderReport
{
    int minor = 0;         // the render node, once known
    quint64 failedGen = 0; // a dmabuf set that did not import
    bool notGl = false;    // the scene graph is not on OpenGL
    bool shown = false;    // a frame is on screen
    quint64 epoch = 0;     // the item's source when it was rendered
};

// Sends the fenced Release of the buffer a new frame replaced once that
// frame's GL work is queued (QQuickWindow::afterRendering), and lets go of
// the sets nothing shows any more. Render thread.
class ReleaseHook : public QObject
{
public:
    explicit ReleaseHook(QQuickWindow *window);
    void releaseAfterRendering(BufferSet *set, quint32 index)
    {
        m_set = set;
        m_index = index;
    }
    void dropAfterRendering(std::unique_ptr<BufferSet> set);

private:
    void afterRendering();

    BufferSet *m_set = nullptr;
    quint32 m_index = 0;
    std::vector<std::unique_ptr<BufferSet>> m_drop;
};

// A plain node that holds the texture node once there is a frame (a
// texture node without a texture is never handed to the renderer).
class VideoNode : public QSGNode
{
public:
    explicit VideoNode(QQuickWindow *window);
    ~VideoNode() override;

    // Applies the hand-off: imports a new set, shows the frame, trims;
    // fills `report`. `rect` is the item's.
    void apply(Handoff &h, QQuickWindow *window, const QRectF &rect, RenderReport *report);
    // The texture on screen (null before the first frame), for a texture
    // provider; its rect and filtering, for items that place it themselves.
    QSGTexture *texture() const;
    void setRect(const QRectF &rect);
    void setFiltering(QSGTexture::Filtering filtering);

private:
    void show(Handoff::Frame &f);
    void trim(quint64 gen);
    void dropOlder();

    std::map<quint64, std::unique_ptr<BufferSet>> m_sets;
    QSGSimpleTextureNode *m_picture = nullptr;
    BufferSet *m_shownSet = nullptr;
    quint64 m_shownGen = 0;
    quint32 m_shownIndex = 0;
    QSGTexture::Filtering m_filtering = QSGTexture::Linear;
    ReleaseHook *m_hook;
};
