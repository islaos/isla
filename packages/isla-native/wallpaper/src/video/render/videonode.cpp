// VideoNode: the hand-off applied on the render thread (import, show, trim) and ReleaseHook's fenced releases after the frame renders.
#include "videonode.h"

#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsgsimpletexturenode.h>
#include <QtQuick/qsgtexturematerial.h>

ReleaseHook::ReleaseHook(QQuickWindow *window)
{
    connect(window, &QQuickWindow::afterRendering, this, &ReleaseHook::afterRendering, Qt::DirectConnection);
}

void ReleaseHook::dropAfterRendering(std::unique_ptr<BufferSet> set)
{
    if (set)
        m_drop.push_back(std::move(set));
}

void ReleaseHook::afterRendering()
{
    if (m_set) {
        m_set->release(m_index, true);
        m_set = nullptr;
    }
    m_drop.clear();
}

VideoNode::VideoNode(QQuickWindow *window) : m_hook(new ReleaseHook(window)) {}

VideoNode::~VideoNode()
{
    // The texture node goes with this node's children, before the sets
    // holding its texture.
    removeAllChildNodes();
    delete m_picture;
    delete m_hook;
    m_sets.clear();
}

void VideoNode::apply(Handoff &h, QQuickWindow *window, const QRectF &rect, RenderReport *report)
{
    // First, before a newer player's buffers come in: the sets of players
    // that are gone keep only the buffer on screen.
    if (h.trimGen > 0) {
        trim(h.trimGen);
        if (h.frame && h.frame->gen <= h.trimGen)
            h.frame.reset();
        h.trimGen = 0;
    }
    if (h.set) {
        Handoff::NewSet s = std::move(*h.set);
        h.set.reset();
        auto set = BufferSet::create(s.layout, s.fds, window, s.channel);
        if (set)
            m_sets[s.gen] = std::move(set);
        else
            report->failedGen = s.gen;
    }
    if (h.frame) {
        Handoff::Frame f = *h.frame;
        h.frame.reset();
        show(f);
    }
    setRect(rect);
    report->shown = m_shownSet != nullptr;
}

QSGTexture *VideoNode::texture() const
{
    return m_picture ? m_picture->texture() : nullptr;
}

void VideoNode::setRect(const QRectF &rect)
{
    if (m_picture && m_picture->rect() != rect)
        m_picture->setRect(rect);
}

void VideoNode::setFiltering(QSGTexture::Filtering filtering)
{
    if (m_filtering == filtering)
        return;
    m_filtering = filtering;
    if (m_picture) {
        m_picture->setFiltering(filtering);
        m_picture->markDirty(QSGNode::DirtyMaterial);
    }
}

void VideoNode::show(Handoff::Frame &f)
{
    const auto it = m_sets.find(f.gen);
    if (it == m_sets.end() || f.index >= it->second->count())
        return;
    BufferSet *set = it->second.get();
    QSGTexture *tex = set->show(f.index);
    if (!tex)
        return;
    // The buffer it replaces goes back once this frame's reads are queued;
    // a memfd slot was copied, so it goes back at once.
    if (!set->dmabuf())
        set->release(f.index, false);
    else if (m_shownSet == set && m_shownIndex != f.index)
        m_hook->releaseAfterRendering(set, m_shownIndex);
    m_shownSet = set;
    m_shownGen = f.gen;
    m_shownIndex = f.index;
    if (!m_picture) {
        m_picture = new QSGSimpleTextureNode;
        m_picture->setOwnsTexture(false);
        m_picture->setFiltering(m_filtering);
        appendChildNode(m_picture);
    }
    // A mipmapped texture (a picture) samples its chain when drawn small.
    const QSGTexture::Filtering mip = tex->hasMipmaps() ? QSGTexture::Linear : QSGTexture::None;
    static_cast<QSGOpaqueTextureMaterial *>(m_picture->material())->setMipmapFiltering(mip);
    static_cast<QSGOpaqueTextureMaterial *>(m_picture->opaqueMaterial())->setMipmapFiltering(mip);
    m_picture->setTexture(tex);
    m_picture->markDirty(QSGNode::DirtyMaterial);
    dropOlder();
}

void VideoNode::trim(quint64 gen)
{
    for (auto it = m_sets.begin(); it != m_sets.end();) {
        if (it->first > gen) {
            ++it;
        } else if (it->second.get() == m_shownSet) {
            m_shownSet->keepOnly(m_shownIndex);
            ++it;
        } else {
            m_hook->dropAfterRendering(std::move(it->second));
            it = m_sets.erase(it);
        }
    }
}

// Sets older than the one on screen never show again.
void VideoNode::dropOlder()
{
    for (auto it = m_sets.begin(); it != m_sets.end() && it->first < m_shownGen;) {
        m_hook->dropAfterRendering(std::move(it->second));
        it = m_sets.erase(it);
    }
}
