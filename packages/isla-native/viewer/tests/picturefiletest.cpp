// Isla.Viewer's file checks: the picture magic bytes (PNG, JPEG, GIF, WebP, AVIF) open and anything else is refused, links and FIFOs never open, and the 256 MiB picture and 64 GiB video caps hold.
#include <QtCore/qfile.h>
#include <QtCore/qtemporarydir.h>
#include <QtTest/qtest.h>

#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

#include "viewerrors.h"

namespace {

QByteArray padded(QByteArray head)
{
    head.append(QByteArray(64, '\0'));
    return head;
}

QByteArray ftyp(const char *brand)
{
    QByteArray head("\x00\x00\x00\x18"
                    "ftyp",
                    8);
    head.append(brand, 4);
    head.append("\x00\x00\x00\x00"
                "mif1miaf",
                12);
    return padded(head);
}

} // namespace

class PictureFileTest : public QObject
{
    Q_OBJECT

    QTemporaryDir m_tmp;

    QString write(const QString &name, const QByteArray &bytes, qint64 size = 0)
    {
        const QString path = m_tmp.path() + QLatin1Char('/') + name;
        QFile f(path);
        if (!f.open(QIODevice::WriteOnly) || f.write(bytes) != bytes.size())
            return {};
        if (size > 0 && !f.resize(size))
            return {};
        return path;
    }

private slots:
    void initTestCase() { QVERIFY(m_tmp.isValid()); }

    void magic_data()
    {
        QTest::addColumn<QByteArray>("bytes");
        QTest::addColumn<int>("kind");
        QTest::newRow("png") << padded(QByteArray("\x89PNG\r\n\x1a\n", 8)) << int(MediaMagic::Kind::Png);
        QTest::newRow("jpeg") << padded(QByteArray("\xff\xd8\xff\xe0", 4)) << int(MediaMagic::Kind::Jpeg);
        QTest::newRow("gif87a") << padded("GIF87a") << int(MediaMagic::Kind::Gif);
        QTest::newRow("gif89a") << padded("GIF89a") << int(MediaMagic::Kind::Gif);
        QTest::newRow("webp") << padded(QByteArray("RIFF\x10\x00\x00\x00WEBPVP8 ", 16)) << int(MediaMagic::Kind::Webp);
        QTest::newRow("avif") << ftyp("avif") << int(MediaMagic::Kind::Avif);
        QTest::newRow("avis") << ftyp("avis") << int(MediaMagic::Kind::Avif);
        QTest::newRow("mif1") << ftyp("mif1") << int(MediaMagic::Kind::Avif);
        QTest::newRow("mp4") << ftyp("isom") << int(MediaMagic::Kind::Video);
        QTest::newRow("heic") << ftyp("heic") << int(MediaMagic::Kind::None);
        QTest::newRow("riff-wave") << padded(QByteArray("RIFF\x10\x00\x00\x00WAVEfmt ", 16))
                                   << int(MediaMagic::Kind::None);
        QTest::newRow("gif-short") << QByteArray("GIF8") << int(MediaMagic::Kind::None);
        QTest::newRow("bmp") << padded("BM") << int(MediaMagic::Kind::None);
        QTest::newRow("text") << padded("hello, world") << int(MediaMagic::Kind::None);
    }

    void magic()
    {
        QFETCH(QByteArray, bytes);
        QFETCH(int, kind);
        const auto *b = reinterpret_cast<const unsigned char *>(bytes.constData());
        QCOMPARE(int(MediaMagic::sniff(b, int(bytes.size()))), kind);
    }

    void picturesOnly()
    {
        const VideoFile png = VideoFile::open(
            write(QStringLiteral("a.png"), padded(QByteArray("\x89PNG\r\n\x1a\n", 8))), ViewErrors::pictures());
        QCOMPARE(png.error(), QString());
        QVERIFY(png.fd() >= 0);
        QCOMPARE(int(png.kind()), int(MediaMagic::Kind::Png));
        const VideoFile mp4 = VideoFile::open(write(QStringLiteral("b.png"), ftyp("isom")), ViewErrors::pictures());
        QCOMPARE(mp4.error(), QStringLiteral("not-image"));
        QCOMPARE(mp4.fd(), -1);
        const VideoFile text = VideoFile::open(write(QStringLiteral("c.png"), padded("plain")), ViewErrors::pictures());
        QCOMPARE(text.error(), QStringLiteral("not-image"));
        QCOMPARE(VideoFile::open(m_tmp.path() + QStringLiteral("/none.png"), ViewErrors::pictures()).error(),
                 QStringLiteral("missing"));
    }

    void mediaTakesBoth()
    {
        const VideoFile gif = VideoFile::open(write(QStringLiteral("d.gif"), padded("GIF89a")), ViewErrors::media());
        QCOMPARE(gif.error(), QString());
        QCOMPARE(int(gif.kind()), int(MediaMagic::Kind::Gif));
        const VideoFile mp4 = VideoFile::open(write(QStringLiteral("e.mp4"), ftyp("isom")), ViewErrors::media());
        QCOMPARE(mp4.error(), QString());
        QCOMPARE(int(mp4.kind()), int(MediaMagic::Kind::Video));
        const VideoFile text = VideoFile::open(write(QStringLiteral("f.mp4"), padded("plain")), ViewErrors::media());
        QCOMPARE(text.error(), QStringLiteral("not-video"));
    }

    void noLinkNoFifo()
    {
        const QString target = write(QStringLiteral("g.png"), padded(QByteArray("\x89PNG\r\n\x1a\n", 8)));
        const QString link = m_tmp.path() + QStringLiteral("/link.png");
        QVERIFY(symlink(target.toLocal8Bit().constData(), link.toLocal8Bit().constData()) == 0);
        QCOMPARE(VideoFile::open(link, ViewErrors::pictures()).error(), QStringLiteral("not-image"));
        const QString fifo = m_tmp.path() + QStringLiteral("/fifo.png");
        QVERIFY(mkfifo(fifo.toLocal8Bit().constData(), 0600) == 0);
        QCOMPARE(VideoFile::open(fifo, ViewErrors::pictures()).error(), QStringLiteral("not-image"));
    }

    // Sparse files: the caps read the size, never the bytes.
    void caps()
    {
        const QByteArray png = padded(QByteArray("\x89PNG\r\n\x1a\n", 8));
        const VideoFile atCap = VideoFile::open(write(QStringLiteral("h.png"), png, ViewErrors::kMaxPictureBytes),
                                                ViewErrors::pictures());
        QCOMPARE(atCap.error(), QString());
        const VideoFile over = VideoFile::open(write(QStringLiteral("i.png"), png, ViewErrors::kMaxPictureBytes + 1),
                                               ViewErrors::media());
        QCOMPARE(over.error(), QStringLiteral("too-large"));
        QCOMPARE(ViewErrors::fileLimit(over.size()), QStringLiteral("256 MiB"));
        const QString big = write(QStringLiteral("j.mp4"), ftyp("isom"), ViewErrors::kMaxVideoBytes + 1);
        if (big.isEmpty())
            QSKIP("this file system takes no 64 GiB sparse file");
        QCOMPARE(VideoFile::open(big, ViewErrors::media()).error(), QStringLiteral("too-large"));
        const QString video = write(QStringLiteral("k.mp4"), ftyp("isom"), ViewErrors::kMaxVideoBytes);
        QCOMPARE(VideoFile::open(video, ViewErrors::media()).error(), QString());
        // The wallpaper keeps its 1 GiB.
        QCOMPARE(VideoFile::open(video).error(), QStringLiteral("too-large"));
    }

    void tooLargeLimits()
    {
        wallproto::Packet p = wallproto::make(wallproto::Error);
        p.code = wallproto::ErrorTooLarge;
        p.width = 20000;
        p.height = 20000;
        QCOMPARE(ViewErrors::limit(p, true), QStringLiteral("20000x20000"));
        p.width = 9000;
        p.height = 8000;
        QCOMPARE(ViewErrors::limit(p, true), QStringLiteral("9000x8000"));
        p.width = 4000;
        p.height = 3000;
        QCOMPARE(ViewErrors::limit(p, true), QString());
        QCOMPARE(ViewErrors::name(wallproto::ErrorNotVideo, true), QStringLiteral("not-image"));
        QCOMPARE(ViewErrors::name(wallproto::ErrorDecodeFailed, false), QStringLiteral("damaged"));
    }
};

QTEST_GUILESS_MAIN(PictureFileTest)
#include "picturefiletest.moc"
