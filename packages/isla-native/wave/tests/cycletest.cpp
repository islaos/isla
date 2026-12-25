// Cycle's easings as QML hands them over: a list<real> property, a JS array and an Easing type, each checked against the curve it stands for.
#include <QtCore/qeasingcurve.h>
#include <QtQml/qqmlcomponent.h>
#include <QtQml/qqmlengine.h>
#include <QtTest/qtest.h>

#include <cmath>
#include <memory>

using namespace Qt::StringLiterals;

namespace {
// CalButton's halo: sin(PI * InOutSine(h)) for h 0 to 0.5, as four cubic
// segments (within 0.0008 of the curve), and its mirror.
const char *const kQml = R"(
import QtQml
import Isla.Wave

QtObject {
    readonly property list<real> swell: [0.0833, 0.0, 0.1667, 0.0412, 0.25, 0.1193, 0.3333, 0.1974, 0.4167, 0.3137, 0.5, 0.444, 0.5833, 0.5743, 0.6667, 0.7173, 0.75, 0.8247, 0.8333, 0.9321, 0.9167, 1.0, 1.0, 1.0]
    readonly property list<real> settle: [0.0833, 0.0, 0.1667, 0.0679, 0.25, 0.1753, 0.3333, 0.2827, 0.4167, 0.4257, 0.5, 0.556, 0.5833, 0.6863, 0.6667, 0.8026, 0.75, 0.8807, 0.8333, 0.9588, 0.9167, 1.0, 1.0, 1.0]
    property Cycle fromProperty: Cycle { keys: [0, -6, 0]; durations: [800, 800]; easings: [swell, settle] }
    property Cycle fromArray: Cycle { keys: [0, -6]; durations: [800]; easings: [[0.0833, 0.0, 0.1667, 0.0412, 0.25, 0.1193, 0.3333, 0.1974, 0.4167, 0.3137, 0.5, 0.444, 0.5833, 0.5743, 0.6667, 0.7173, 0.75, 0.8247, 0.8333, 0.9321, 0.9167, 1.0, 1.0, 1.0]] }
    property Cycle fromType: Cycle { keys: [0, 1, 0]; durations: [1000, 1000]; easings: [Easing.InOutSine, Easing.OutCubic] }
    property Cycle linear: Cycle { keys: [0, 14, -12]; durations: [165, 165] }
}
)";

// The halo's level at h (0 to 1 over the whole pulse), in px.
qreal halo(qreal h)
{
    const qreal inOutSine = -(std::cos(M_PI * h) - 1) / 2;
    return -6 * std::sin(M_PI * inOutSine);
}

qreal valueAt(QObject *cycle, qreal ms)
{
    qreal out = 0;
    QMetaObject::invokeMethod(cycle, "valueAt", Q_RETURN_ARG(qreal, out), Q_ARG(qreal, ms));
    return out;
}
} // namespace

class CycleTest : public QObject
{
    Q_OBJECT

private:
    QQmlEngine m_engine;
    std::unique_ptr<QObject> m_root;

    QObject *cycle(const char *name) { return m_root->property(name).value<QObject *>(); }

private slots:
    void initTestCase()
    {
        // The module from this build; Qt's own modules from the usual paths.
        m_engine.addImportPath(QStringLiteral(ISLA_WAVE_BUILD_QML));
        QQmlComponent component(&m_engine);
        component.setData(kQml, QUrl(u"qrc:/cycletest.qml"_s));
        m_root.reset(component.create());
        QVERIFY2(m_root, qPrintable(component.errorString()));
    }

    // The regression: a list<real> arrives as QList<double>, which once
    // fell through to the Easing type 0 (Linear).
    void splineFromListProperty()
    {
        QObject *c = cycle("fromProperty");
        for (int i = 0; i <= 40; ++i) {
            const qreal p = i / 40.0;
            QVERIFY2(std::abs(valueAt(c, 800 * p) - halo(p / 2)) < 0.006, qPrintable(u"swell at %1"_s.arg(p)));
            QVERIFY2(std::abs(valueAt(c, 800 + 800 * p) - halo(0.5 + p / 2)) < 0.006,
                     qPrintable(u"settle at %1"_s.arg(p)));
        }
        // Linear would be -1.5 here.
        QVERIFY(std::abs(valueAt(c, 200) - halo(0.125)) < 0.006);
    }

    void splineFromArray()
    {
        QObject *c = cycle("fromArray");
        for (int i = 0; i <= 20; ++i)
            QVERIFY(std::abs(valueAt(c, 40.0 * i) - halo(i / 40.0)) < 0.006);
    }

    void easingTypes()
    {
        QObject *c = cycle("fromType");
        const QEasingCurve in(QEasingCurve::InOutSine), out(QEasingCurve::OutCubic);
        for (int i = 0; i <= 20; ++i) {
            const qreal p = i / 20.0;
            QCOMPARE(valueAt(c, 1000 * p), in.valueForProgress(p));
            QCOMPARE(valueAt(c, 1000 + 1000 * p), 1 - out.valueForProgress(p));
        }
    }

    void linearByDefault()
    {
        QObject *c = cycle("linear");
        QCOMPARE(valueAt(c, 82.5), 7.0);
        QCOMPARE(valueAt(c, 247.5), 1.0);
    }
};

QTEST_GUILESS_MAIN(CycleTest)
#include "cycletest.moc"
