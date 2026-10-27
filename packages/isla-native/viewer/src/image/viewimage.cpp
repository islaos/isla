// ViewImage: its properties, when a View or a Watch player runs (refresh), visibility, the render pass with its texture provider, and exportPng.
#include "viewimage.h"

#include "devicescale.h"
#include "imageexport.h"
#include "imagetexture.h"
#include "launch.h"
#include "scope.h"

#include <QtCore/qdebug.h>

ViewImage::ViewImage(QQuickItem *parent) : QQuickItem(parent), m_feed(this), m_watch(&m_feed, QStringLiteral("animation"))
{
    setFlag(ItemHasContents, true);
    m_viewTimeout.setSingleShot(true);
    m_viewTimeout.setInterval(15000);
    connect(&m_viewTimeout, &QTimer::timeout, this, [this] {
        if (m_view)
            m_view->kill();
        fail(QStringLiteral("timeout"));
    });
    connect(&m_feed, &FrameFeed::minorKnown, this, &ViewImage::refresh);
    connect(&m_feed, &FrameFeed::notGl, this, [this] { fail(QStringLiteral("gpu")); });
    connect(&m_feed, &FrameFeed::delivered, this, [this](qint64 us) { m_frameUs = us; });
    connect(&m_feed, &FrameFeed::firstShown, this, [this] {
        m_startMs = int(m_since.elapsed());
        emit startMsChanged();
        m_status = QStringLiteral("ready");
        emit statusChanged();
        emit factsChanged(); // exportable
        refresh();
    });
    // The still stays: the animation alone is given up.
    const auto giveUp = [this] {
        m_watchGaveUp = true;
    };
    connect(&m_watch, &WatchLink::failed, this, giveUp);
    connect(&m_watch, &WatchLink::crashed, this, giveUp);
}

ViewImage::~ViewImage()
{
    stopPlayers();
    ImageTexture::release(m_provider, window());
}

void ViewImage::setSource(const QString &source)
{
    if (m_source == source)
        return;
    stopPlayers();
    m_source = source;
    m_error.clear();
    m_limit.clear();
    m_codec.clear();
    m_imageSize = QSize();
    m_animated = m_viewDone = m_watchGaveUp = false;
    m_startMs = 0;
    m_frameUs = 0;
    m_feed.clear();
    m_since.start();
    emit sourceChanged();
    emit factsChanged();
    emit startMsChanged();
    m_status = source.isEmpty() ? QString() : QStringLiteral("loading");
    emit statusChanged();
    refresh();
}

void ViewImage::setPlaying(bool playing)
{
    if (m_playing == playing)
        return;
    m_playing = playing;
    emit playingChanged();
    refresh();
}

bool ViewImage::available() const
{
    return Launch::available();
}

// The one place that decides which player runs.
void ViewImage::refresh()
{
    if (m_source.isEmpty() || !m_error.isEmpty())
        return;
    if (!isVisible() || !window()) {
        stopPlayers();
        return;
    }
    if (!m_viewDone) {
        if (!m_view && !m_opening && Scope::whenDecided(this, [this] { refresh(); }))
            startView();
        return;
    }
    const bool moving = m_animated && m_playing && m_feed.shown() && !m_watchGaveUp;
    if (!moving) {
        cancelOpen();
        m_watch.quit(true);
        return;
    }
    if (m_feed.minor() == 0)
        update(); // the render pass learns the render node
    else if (!m_watch.running() && !m_opening)
        startWatch();
}

void ViewImage::stopPlayers()
{
    m_viewTimeout.stop();
    cancelOpen();
    if (m_view && !m_viewDone)
        m_feed.stop(false);
    quitPlayer(m_view);
    m_intake.reset();
    m_watch.quit(true);
}

void ViewImage::fail(const QString &error, const QString &limit)
{
    qWarning().noquote() << "isla: Isla Viewer cannot show" << m_source << ":" << error << limit;
    stopPlayers();
    m_error = error;
    m_limit = limit;
    m_status = QStringLiteral("error");
    emit statusChanged();
    emit factsChanged(); // exportable
}

void ViewImage::itemChange(ItemChange change, const ItemChangeData &data)
{
    QQuickItem::itemChange(change, data);
    if (change == ItemSceneChange || change == ItemVisibleHasChanged)
        refresh();
}

QSGNode *ViewImage::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    QSGNode *node = m_feed.paint(old, window(), boundingRect(), deviceScale(this));
    m_shownTexture = FrameFeed::textureOf(node);
    if (m_provider)
        m_provider->set(m_shownTexture);
    return node;
}

QSGTextureProvider *ViewImage::textureProvider() const
{
    // A provider asked for after the picture showed starts with it.
    if (!m_provider) {
        m_provider = new ImageTexture;
        m_provider->set(m_shownTexture);
    }
    return m_provider;
}

// The scene graph goes (the item left its window): the provider with it.
void ViewImage::releaseResources()
{
    ImageTexture::release(m_provider, window());
    m_provider = nullptr;
    m_shownTexture = nullptr;
}

bool ViewImage::exportable() const
{
    const qint64 w = m_imageSize.width(), h = m_imageSize.height();
    return m_status == QLatin1String("ready") && w >= 1 && h >= 1 && w <= wallproto::kMaxImageSide
           && h <= wallproto::kMaxImageSide && quint64(w * h) <= wallproto::kMaxImagePixels;
}

bool ViewImage::exportPng(const QString &path)
{
    if (path.isEmpty() || !exportable())
        return false;
    auto *job = new ImageExport(m_source, path, this);
    connect(job, &ImageExport::finished, this, &ViewImage::exported);
    return true;
}
