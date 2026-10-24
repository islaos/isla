// FrameGate: waits for a window's next swapped frames, so a change (the island hidden for a capture) has reached the compositor before the screen is copied.
#pragma once

#include <QtCore/qmetaobject.h>
#include <QtCore/qobject.h>
#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

// wait(n) asks `item`'s window for a frame and emits `passed` once n
// frames have been swapped since (counted on the GUI thread, the swap
// signal queued from the render thread); connected only while waiting.
// An item not in a window yet waits to be put in one. A window that is
// gone or not exposed never swaps: the caller keeps a timeout.
class QQuickWindow;

class FrameGate : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QQuickItem *item MEMBER m_item NOTIFY itemChanged)

public:
    explicit FrameGate(QObject *parent = nullptr);
    ~FrameGate() override;

    Q_INVOKABLE void wait(int frames);
    Q_INVOKABLE void cancel();

signals:
    void itemChanged();
    void passed();

private:
    void follow(QQuickWindow *window);
    void swapped();

    QPointer<QQuickItem> m_item;
    QMetaObject::Connection m_connection;
    int m_left = 0;
};
