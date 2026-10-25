// FenceWait's tests: a frame is handed on once its fence is readable, and a dropped wait never fires, even when a new fence reuses its fd number before the event loop runs (a stalled GUI thread).
#include <QtCore/qcoreapplication.h>
#include <QtTest/qtest.h>

#include <memory>
#include <unistd.h>

#include "fencewait.h"

class FenceWaitTest : public QObject
{
    Q_OBJECT

private slots:
    // Readable at once: not pending, `done` never runs (the caller goes on).
    void signalledAtOnce()
    {
        int p[2];
        QVERIFY(pipe(p) == 0);
        QVERIFY(write(p[1], "x", 1) == 1);
        int done = 0;
        FenceWait wait(p[0], -1, [&done] { done++; });
        QVERIFY(!wait.pending());
        QCoreApplication::processEvents();
        QCOMPARE(done, 0);
        close(p[1]);
    }

    // Pending until readable, then `done` once.
    void doneOnce()
    {
        int p[2];
        QVERIFY(pipe(p) == 0);
        int done = 0;
        std::unique_ptr<FenceWait> wait;
        wait = std::make_unique<FenceWait>(p[0], -1, [&] {
            done++;
            wait.reset();
        });
        QVERIFY(wait->pending());
        QCoreApplication::processEvents();
        QCOMPARE(done, 0);
        QVERIFY(write(p[1], "x", 1) == 1);
        QTRY_COMPARE(done, 1);
        QCoreApplication::processEvents();
        QCOMPARE(done, 1);
        close(p[1]);
    }

    // The first frame's fence signals, but before the event loop runs a
    // second frame replaces it (its wait dropped) and its fence takes the
    // same fd number, then signals too: only the second frame is handed on.
    void reusedFdNumber()
    {
        int a[2];
        QVERIFY(pipe(a) == 0);
        int first = 0, second = 0;
        auto wait = std::make_unique<FenceWait>(a[0], -1, [&first] { first++; });
        const int number = a[0];
        QVERIFY(wait->pending());
        QVERIFY(write(a[1], "x", 1) == 1);
        wait.reset(); // closes a[0]
        close(a[1]);
        int b[2];
        QVERIFY(pipe(b) == 0);
        QCOMPARE(b[0], number);
        std::unique_ptr<FenceWait> next;
        next = std::make_unique<FenceWait>(b[0], -1, [&] {
            second++;
            next.reset();
        });
        QVERIFY(next->pending());
        QVERIFY(write(b[1], "x", 1) == 1);
        QTRY_COMPARE(second, 1);
        for (int i = 0; i < 5; i++)
            QCoreApplication::processEvents();
        QCOMPARE(first, 0);
        QCOMPARE(second, 1);
        close(b[1]);
    }
};

QTEST_GUILESS_MAIN(FenceWaitTest)
#include "fencewaittest.moc"
