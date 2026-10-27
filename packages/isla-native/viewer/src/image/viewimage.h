// ViewImage: a picture in Isla Viewer, decoded once by a sandboxed View player into one memfd, shown as a texture other items can use; an animated one then plays muted on a Watch player.
#pragma once

#include <QtCore/qelapsedtimer.h>
#include <QtCore/qtimer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

#include <optional>

#include "framefeed.h"
#include "watchlink.h"

class ImageTexture;

// The View player decodes the picture (upright, fitted within
// kMaxViewPixels) and exits after its one frame. The picture is drawn
// scaled to the item (linear, with mipmaps when smaller; nearest above
// twice the buffer's size). Animated: after that frame a muted, looping
// Watch plays while `playing` and visible, and quits otherwise, the frame
// on screen staying. exportPng writes the source at its own size with
// its alpha (the first frame) through a one-shot Export player
// (ImageExport), never the shown buffer.
class ViewImage : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(bool playing READ playing WRITE setPlaying NOTIFY playingChanged)
    // "", "loading", "ready" or "error"; error and limit as ViewErrors.
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)
    Q_PROPERTY(QString error READ error NOTIFY statusChanged)
    Q_PROPERTY(QString limit READ limit NOTIFY statusChanged)
    // The source's own size (upright), its codec, whether it moves.
    Q_PROPERTY(int imageWidth READ imageWidth NOTIFY factsChanged)
    Q_PROPERTY(int imageHeight READ imageHeight NOTIFY factsChanged)
    Q_PROPERTY(bool animated READ animated NOTIFY factsChanged)
    Q_PROPERTY(QString codec READ codec NOTIFY factsChanged)
    // From `source` set to the first picture on screen.
    Q_PROPERTY(int startMs READ startMs NOTIFY startMsChanged)
    // Whether the sandboxed player can run at all (its binary and bwrap).
    Q_PROPERTY(bool available READ available CONSTANT)
    // Ready, and the source within the export caps (kMaxImageSide a side,
    // kMaxImagePixels in all): exportPng can start.
    Q_PROPERTY(bool exportable READ exportable NOTIFY factsChanged)

public:
    explicit ViewImage(QQuickItem *parent = nullptr);
    ~ViewImage() override;

    QString source() const { return m_source; }
    void setSource(const QString &source);
    bool playing() const { return m_playing; }
    void setPlaying(bool playing);
    QString status() const { return m_status; }
    QString error() const { return m_error; }
    QString limit() const { return m_limit; }
    int imageWidth() const { return m_imageSize.width(); }
    int imageHeight() const { return m_imageSize.height(); }
    bool animated() const { return m_animated; }
    QString codec() const { return m_codec; }
    int startMs() const { return m_startMs; }
    bool available() const;
    bool exportable() const;

    // Writes the source to `path` as a PNG at its own size with its alpha
    // (missing folders made, through a temporary file renamed into
    // place); false when it cannot start (not exportable). `exported`
    // follows: error "" or too-large, damaged, crashed, timeout,
    // unavailable, write.
    Q_INVOKABLE bool exportPng(const QString &path);

    bool isTextureProvider() const override { return true; }
    QSGTextureProvider *textureProvider() const override;

signals:
    void sourceChanged();
    void playingChanged();
    void statusChanged();
    void factsChanged();
    void startMsChanged();
    void exported(const QString &path, bool ok, const QString &error);

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;
    void itemChange(ItemChange change, const ItemChangeData &data) override;
    void releaseResources() override;

private:
    void refresh();
    void startView();
    void startWatch();
    void openSource(void (ViewImage::*then)(const VideoFile &));
    void cancelOpen();
    void onViewFile(const VideoFile &file);
    void onWatchFile(const VideoFile &file);
    void onViewPacket(const wallproto::Packet &p, FdList &fds);
    void onViewReady(const wallproto::Packet &p);
    void onViewBuffers(const wallproto::Packet &p, FdList &fds);
    void onViewEnd();
    void stopPlayers();
    void fail(const QString &error, const QString &limit = {});

    QString m_source, m_status, m_error, m_limit, m_codec;
    bool m_playing = true, m_animated = false, m_viewDone = false, m_watchGaveUp = false;
    QSize m_imageSize;
    int m_startMs = 0;
    qint64 m_frameUs = 0;
    QElapsedTimer m_since;
    // The source's open on a worker: pending, and its generation (a later
    // one, or a stop, drops a late answer).
    bool m_opening = false;
    quint64 m_openGeneration = 0;
    PlayerPtr m_view;
    std::optional<wallproto::ViewIntake> m_intake;
    QTimer m_viewTimeout;
    FrameFeed m_feed;
    WatchLink m_watch;
    // Render thread: the provider, and the texture the node shows.
    mutable ImageTexture *m_provider = nullptr;
    QSGTexture *m_shownTexture = nullptr;
};
