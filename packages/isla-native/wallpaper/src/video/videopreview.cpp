// VideoPreview: the Preview player started and stopped with `active`, its memfd slots mapped and the named slot uploaded on the render thread.
#include "videopreview.h"

#include "scope.h"
#include "videofile.h"

#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsgsimpletexturenode.h>

#include <ctime>

namespace {

constexpr int kWidth = 320;
constexpr int kHeight = 180;

// The preview's set and the texture node over it, a plain node until the
// first frame (a texture node never goes to the renderer without one).
class PreviewNode : public QSGNode
{
public:
    ~PreviewNode() override
    {
        removeAllChildNodes();
        delete picture;
    }
    std::unique_ptr<BufferSet> set;
    // The set on screen while a new one waits for its first frame.
    std::unique_ptr<BufferSet> previous;
    QSGSimpleTextureNode *picture = nullptr;
};

} // namespace

VideoPreview::VideoPreview(QQuickItem *parent) : QQuickItem(parent)
{
    setFlag(ItemHasContents, true);
    m_fadeOut.setSingleShot(true);
    m_fadeOut.setInterval(200);
    connect(&m_fadeOut, &QTimer::timeout, this, &VideoPreview::clear);
}

VideoPreview::~VideoPreview()
{
    m_player.reset();
}

void VideoPreview::setSource(const QString &source)
{
    if (m_source == source)
        return;
    m_source = source;
    emit sourceChanged();
    stop();
    clear();
    refresh();
}

void VideoPreview::setActive(bool active)
{
    if (m_active == active)
        return;
    m_active = active;
    emit activeChanged();
    if (active) {
        m_fadeOut.stop();
    } else {
        stop();
        m_fadeOut.start();
    }
    refresh();
}

void VideoPreview::refresh()
{
    if (!m_active || m_source.isEmpty() || m_player || !Scope::whenDecided(this, [this] { refresh(); }))
        return;
    VideoFile file = VideoFile::open(m_source);
    if (!file.error().isEmpty())
        return;
    m_player = PlayerProcess::start(
        0, QStringLiteral("preview"), [this](const wallproto::Packet &p, FdList &fds) { onPacket(p, fds); },
        [this](bool) { m_player.reset(); });
    if (!m_player)
        return;
    m_intake.emplace(kWidth, kHeight, wallproto::kMaxSlots, false);
    wallproto::Packet open = wallproto::make(wallproto::Open);
    open.mode = wallproto::ModePreview;
    open.decoder = wallproto::DecoderCpu;
    open.width = kWidth;
    open.height = kHeight;
    open.flags = wallproto::kFlagCap30;
    const int fd = file.fd();
    m_player->send(open, &fd, 1);
}

// The player ends; the picture stays until clear().
void VideoPreview::stop()
{
    m_player.reset();
    m_intake.reset();
    QMutexLocker lock(&m_lock);
    m_set.reset();
    m_frame.reset();
}

void VideoPreview::clear()
{
    {
        QMutexLocker lock(&m_lock);
        m_clear = true;
    }
    setShowing(false);
    update();
}

void VideoPreview::setShowing(bool showing)
{
    if (m_showing == showing)
        return;
    m_showing = showing;
    emit showingChanged();
}

void VideoPreview::onPacket(const wallproto::Packet &p, FdList &fds)
{
    timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    const qint64 ns = qint64(now.tv_sec) * 1000000000 + now.tv_nsec;
    auto verdict = wallproto::Verdict::Malformed;
    bool ok = true;
    if (p.kind == wallproto::Ready) {
        verdict = m_intake->ready(p);
    } else if (p.kind == wallproto::Buffers) {
        const Layout layout = Layout::from(p, fds, QSize(kWidth, kHeight), &ok);
        verdict = m_intake->buffers(p);
        if (ok && verdict == wallproto::Verdict::Accept) {
            QMutexLocker lock(&m_lock);
            m_set = NewSet{layout, std::move(fds)};
        }
    } else if (p.kind == wallproto::Frame) {
        verdict = m_intake->frame(p, fds.count() > 0, ns);
        if (verdict == wallproto::Verdict::Accept) {
            QMutexLocker lock(&m_lock);
            m_frame = p.index;
        }
    }
    if (!ok || verdict != wallproto::Verdict::Accept) {
        // An Error (the video cannot play) ends it quietly; anything else
        // broke the protocol.
        if (p.kind != wallproto::Error)
            m_player->kill();
        m_player.reset();
        return;
    }
    update();
}

QSGNode *VideoPreview::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    QMutexLocker lock(&m_lock);
    auto *node = static_cast<PreviewNode *>(old);
    if (m_clear) {
        m_clear = false;
        delete node;
        node = nullptr;
    }
    if (!m_set && !m_frame)
        return node;
    if (!node)
        node = new PreviewNode;
    if (m_set) {
        if (node->picture)
            node->previous = std::move(node->set);
        node->set = BufferSet::create(m_set->layout, m_set->fds, window(), nullptr);
        m_set.reset();
    }
    if (m_frame && node->set) {
        if (QSGTexture *tex = node->set->show(*m_frame)) {
            if (!node->picture) {
                node->picture = new QSGSimpleTextureNode;
                node->picture->setOwnsTexture(false);
                node->picture->setFiltering(QSGTexture::Linear);
                node->appendChildNode(node->picture);
                QMetaObject::invokeMethod(this, [this] { setShowing(m_active); }, Qt::QueuedConnection);
            }
            node->picture->setTexture(tex);
            node->picture->markDirty(QSGNode::DirtyMaterial);
            node->previous.reset();
        }
    }
    m_frame.reset();
    if (node->picture)
        node->picture->setRect(boundingRect());
    return node;
}
