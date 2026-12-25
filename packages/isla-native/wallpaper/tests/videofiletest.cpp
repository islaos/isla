// VideoFile's tests: a Workshop item's `root/./rel` opens only a regular file beneath the root through no symlink (a link, a `..` escape, a linked item folder or a FIFO never opens), and plain paths still open.
#include <QtCore/qdir.h>
#include <QtCore/qfile.h>
#include <QtCore/qtemporarydir.h>
#include <QtTest/qtest.h>

#include <sys/stat.h>
#include <unistd.h>

#include "videofile.h"

namespace {

// The first bytes of an mp4: an ftyp box with brand isom.
QByteArray mp4Head()
{
    QByteArray head("\x00\x00\x00\x18"
                    "ftypisom"
                    "\x00\x00\x02\x00"
                    "isomiso2",
                    24);
    head.append(QByteArray(40, '\0'));
    return head;
}

void writeFile(const QString &path, const QByteArray &bytes)
{
    QFile f(path);
    QVERIFY(f.open(QIODevice::WriteOnly));
    QCOMPARE(f.write(bytes), bytes.size());
}

} // namespace

class VideoFileTest : public QObject
{
    Q_OBJECT

    QTemporaryDir m_tmp;
    QString m_content;
    QString m_outside;

private slots:
    void initTestCase()
    {
        QVERIFY(m_tmp.isValid());
        m_content = m_tmp.path() + QStringLiteral("/content/431960");
        m_outside = m_tmp.path() + QStringLiteral("/outside");
        QVERIFY(QDir().mkpath(m_content + QStringLiteral("/123/sub")));
        QVERIFY(QDir().mkpath(m_outside));
        writeFile(m_content + QStringLiteral("/123/clip.mp4"), mp4Head());
        writeFile(m_content + QStringLiteral("/123/sub/nested.mp4"), mp4Head());
        writeFile(m_outside + QStringLiteral("/secret.mp4"), mp4Head());
        const QByteArray secret = (m_outside + QStringLiteral("/secret.mp4")).toLocal8Bit();
        QVERIFY(symlink(secret.constData(), (m_content + QStringLiteral("/123/link.mp4")).toLocal8Bit().constData())
                == 0);
        QVERIFY(
            symlink(m_outside.toLocal8Bit().constData(), (m_content + QStringLiteral("/456")).toLocal8Bit().constData())
            == 0);
        QVERIFY(mkfifo((m_content + QStringLiteral("/123/fifo.mp4")).toLocal8Bit().constData(), 0600) == 0);
    }

    void opensBeneath()
    {
        VideoFile f = VideoFile::open(m_content + QStringLiteral("/./123/clip.mp4"));
        QCOMPARE(f.error(), QString());
        QVERIFY(f.fd() >= 0);
        VideoFile nested = VideoFile::open(m_content + QStringLiteral("/./123/sub/nested.mp4"));
        QCOMPARE(nested.error(), QString());
    }

    void refusesWhatLeavesTheItem_data()
    {
        QTest::addColumn<QString>("rel");
        QTest::addColumn<QString>("error");
        QTest::newRow("a symlinked file") << QStringLiteral("123/link.mp4") << QStringLiteral("not-video");
        QTest::newRow("a linked item folder") << QStringLiteral("456/secret.mp4") << QStringLiteral("not-video");
        QTest::newRow("dot dot out") << QStringLiteral("123/../../../outside/secret.mp4")
                                     << QStringLiteral("not-video");
        QTest::newRow("absolute") << m_outside + QStringLiteral("/secret.mp4") << QStringLiteral("not-video");
        QTest::newRow("a FIFO") << QStringLiteral("123/fifo.mp4") << QStringLiteral("not-video");
        QTest::newRow("a folder") << QStringLiteral("123/sub") << QStringLiteral("not-video");
        QTest::newRow("missing") << QStringLiteral("123/gone.mp4") << QStringLiteral("missing");
    }

    void refusesWhatLeavesTheItem()
    {
        QFETCH(QString, rel);
        QFETCH(QString, error);
        VideoFile f = VideoFile::open(m_content + QStringLiteral("/./") + rel);
        QCOMPARE(f.error(), error);
        QCOMPARE(f.fd(), -1);
    }

    // A plain path keeps the folder rule: its last part is never a link.
    void plainPaths()
    {
        QCOMPARE(VideoFile::open(m_content + QStringLiteral("/123/clip.mp4")).error(), QString());
        QCOMPARE(VideoFile::open(m_content + QStringLiteral("/123/link.mp4")).error(), QStringLiteral("not-video"));
    }
};

QTEST_GUILESS_MAIN(VideoFileTest)
#include "videofiletest.moc"
