// Cycle: a looping keyframe track written straight into a QML property, stepped by one window's frames.
#pragma once

#include <QtCore/qeasingcurve.h>
#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQml/qqmlparserstatus.h>
#include <QtQml/qqmlproperty.h>

#include "windowclock.h"

// While `running`, writes into `target`'s `property`, once per frame of
// `window`, the value at the cycle's time: `keys` [v0, v1, ... vn] joined
// by n segments of `durations` ms, each eased by its `easings` entry (an
// Easing type, or a bezier spline as easing.bezierCurve lists it; none:
// linear). It loops unless `loops` is false, starts over whenever it
// starts running, `offset` ms into the cycle, after holding that pose for
// `delay` ms. `paused` holds it in place. Stopped, it writes `rest` when
// given. The same motion a SequentialAnimation of NumberAnimations makes,
// without Qt's animation timer: it wakes only its own window
// (WindowClock). Without a window nothing moves.
class Cycle : public QObject, public QQmlParserStatus, public FrameClient
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(QObject *target MEMBER m_target WRITE setTarget NOTIFY changed)
    Q_PROPERTY(QString property MEMBER m_property WRITE setProperty NOTIFY changed)
    Q_PROPERTY(QObject *window READ window WRITE setWindow NOTIFY changed)
    Q_PROPERTY(QList<qreal> keys MEMBER m_keys WRITE setKeys NOTIFY changed)
    Q_PROPERTY(QList<int> durations MEMBER m_durations WRITE setDurations NOTIFY changed)
    Q_PROPERTY(QVariantList easings MEMBER m_easings WRITE setEasings NOTIFY changed)
    Q_PROPERTY(int offset MEMBER m_offset WRITE setOffset NOTIFY changed)
    Q_PROPERTY(int delay MEMBER m_delay NOTIFY changed)
    Q_PROPERTY(bool loops MEMBER m_loops NOTIFY changed)
    Q_PROPERTY(QVariant rest MEMBER m_rest WRITE setRest NOTIFY changed)
    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    Q_PROPERTY(bool paused READ paused WRITE setPaused NOTIFY pausedChanged)

public:
    explicit Cycle(QObject *parent = nullptr);
    ~Cycle() override;

    QObject *window() const { return m_window; }
    void setWindow(QObject *window);
    void setTarget(QObject *target);
    void setProperty(const QString &property);
    void setKeys(const QList<qreal> &keys);
    void setDurations(const QList<int> &durations);
    void setEasings(const QVariantList &easings);
    void setOffset(int offset);
    void setRest(const QVariant &rest);
    bool running() const { return m_running; }
    void setRunning(bool running);
    bool paused() const { return m_paused; }
    void setPaused(bool paused);

    // The value `ms` into the cycle (offset and delay not applied).
    Q_INVOKABLE qreal valueAt(qreal ms) const;

    void classBegin() override {}
    void componentComplete() override;
    void frame(qint64 nowNs) override;

signals:
    void changed();
    void runningChanged();
    void pausedChanged();

private:
    void bind();
    void build();
    void attach();
    void detach();
    void writeAt(qint64 nowNs);
    void writeValue(const QVariant &value);
    qreal total() const;

    QPointer<QObject> m_target;
    QString m_property;
    QQmlProperty m_prop;
    QPointer<QObject> m_window;
    QPointer<WindowClock> m_clock;
    QList<qreal> m_keys;
    QList<int> m_durations;
    QVariantList m_easings;
    QList<QEasingCurve> m_curves;
    QVariant m_rest;
    qint64 m_startNs = 0;
    qint64 m_pausedNs = 0;
    int m_offset = 0;
    int m_delay = 0;
    bool m_loops = true;
    bool m_running = false;
    bool m_paused = false;
    bool m_ready = false;
    bool m_valid = false;
};
