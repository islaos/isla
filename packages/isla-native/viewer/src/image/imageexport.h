// ImageExport: one picture exported at its own size with its alpha, decoded by a one-shot sandboxed Export player and encoded to PNG off the GUI thread.
#pragma once

#include <QtCore/qobject.h>
#include <QtCore/qtimer.h>

#include "bufferset.h"
#include "intake.h"
#include "playerprocess.h"
#include "videofile.h"

// The source opened off the GUI thread, then an Export player (View's
// sandbox and decoders, the processor, no GPU node) sends the picture
// upright at its own size, R G B A with its alpha, in one write-sealed
// memfd checked through ExportIntake; the first frame of an animated one.
// A source above kMaxImageSide a side or kMaxImagePixels is refused by
// the player (never shrunk). PngExport then writes it through a temporary
// file renamed onto `path`. `finished` comes exactly once, then the
// object deletes itself; `error` is "" or one of too-large, damaged,
// crashed, timeout, unavailable, write. GUI thread.
class ImageExport : public QObject
{
    Q_OBJECT

public:
    ImageExport(const QString &source, const QString &path, QObject *parent);
    ~ImageExport() override;

signals:
    void finished(const QString &path, bool ok, const QString &error);

private:
    void onFile(const VideoFile &file);
    void onPacket(const wallproto::Packet &p, FdList &fds);
    void onBuffers(const wallproto::Packet &p, FdList &fds);
    void encode();
    void finish(const QString &error);

    QString m_path;
    PlayerPtr m_player;
    wallproto::ExportIntake m_intake;
    QTimer m_timeout;
    // The decoded pixels, from the Buffers until the encoder takes them.
    int m_pixels = -1;
    Layout m_layout;
    bool m_encoding = false, m_finished = false;
};
