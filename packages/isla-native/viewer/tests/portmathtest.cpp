// ViewPort's math: the fit zoom (inset, never above 100%), steps of 1.25 snapping through fit and 100%, zooming at a point, the pan clamp and the spring settling without overshoot.
#include <QtTest/qtest.h>

#include <cmath>

#include "portmath.h"

class PortMathTest : public QObject
{
    Q_OBJECT

private slots:
    void fit()
    {
        // 4000x3000 in a 1024x792 port less 12 a side: width bound.
        QCOMPARE(PortMath::fitZoom(4000, 3000, 1024, 792, 12), 1000.0 / 4000);
        // Height bound.
        QCOMPARE(PortMath::fitZoom(1000, 4000, 1024, 1024, 12), 1000.0 / 4000);
        // A small picture shows at 100%.
        QCOMPARE(PortMath::fitZoom(200, 100, 1024, 768, 12), 1.0);
        QCOMPARE(PortMath::fitZoom(0, 0, 1024, 768, 12), 1.0);
    }

    void steps()
    {
        const double fit = 0.25, max = 32;
        QCOMPARE(PortMath::stepZoom(fit, true, fit, max), 0.3125);
        // Up through 100%: 0.9 * 1.25 would pass it.
        QCOMPARE(PortMath::stepZoom(0.9, true, fit, max), 1.0);
        QCOMPARE(PortMath::stepZoom(1.0, true, fit, max), 1.25);
        // Down through fit and 100%.
        QCOMPARE(PortMath::stepZoom(0.3, false, fit, max), fit);
        QCOMPARE(PortMath::stepZoom(1.1, false, fit, max), 1.0);
        // Never below fit nor above the maximum.
        QCOMPARE(PortMath::stepZoom(fit, false, fit, max), fit);
        QCOMPARE(PortMath::stepZoom(30, true, fit, max), max);
        // A fit between the zoom and the next step stops there first.
        QCOMPARE(PortMath::stepZoom(0.5, true, 0.6, max), 0.6);
        QCOMPARE(PortMath::stepZoom(1.2, false, 0.99, max), 1.0);
    }

    void zoomAtKeepsThePoint()
    {
        const PortMath::Center c{2000, 1500};
        const double z0 = 0.25, z1 = 1, px = 300, py = -120;
        const PortMath::Center n = PortMath::zoomAt(c, z0, z1, px, py);
        // The source point under the pointer before and after.
        QVERIFY(std::abs((c.x + px / z0) - (n.x + px / z1)) < 1e-9);
        QVERIFY(std::abs((c.y + py / z0) - (n.y + py / z1)) < 1e-9);
        // At the centre, nothing moves.
        const PortMath::Center same = PortMath::zoomAt(c, z0, z1, 0, 0);
        QCOMPARE(same.x, c.x);
        QCOMPARE(same.y, c.y);
    }

    void clamp()
    {
        // Smaller than the port on both axes: centred.
        PortMath::Center c = PortMath::clamp({10, 10}, 0.25, 4000, 3000, 1024, 768);
        QCOMPARE(c.x, 2000.0);
        QCOMPARE(c.y, 1500.0);
        // Larger: the edges stay at the port's edges, no gap.
        c = PortMath::clamp({0, 5000}, 1, 4000, 3000, 1024, 768);
        QCOMPARE(c.x, 512.0);
        QCOMPARE(c.y, 3000.0 - 384);
        // Inside: untouched.
        c = PortMath::clamp({2000, 1500}, 1, 4000, 3000, 1024, 768);
        QCOMPARE(c.x, 2000.0);
        QCOMPARE(c.y, 1500.0);
        // Larger on one axis only.
        c = PortMath::clamp({0, 0}, 1, 4000, 500, 1024, 768);
        QCOMPARE(c.x, 512.0);
        QCOMPARE(c.y, 250.0);
    }

    void springSettles()
    {
        double x = 0, v = 0;
        const double omega = 2 * M_PI / 0.32;
        double peak = 0;
        for (int i = 0; i < 240; i++) {
            PortMath::springStep(x, v, 100, omega, 1.0 / 240);
            peak = std::max(peak, x);
        }
        QVERIFY(std::abs(x - 100) < 0.01);
        QVERIFY(peak <= 100 + 1e-9);
    }
};

QTEST_GUILESS_MAIN(PortMathTest)
#include "portmathtest.moc"
