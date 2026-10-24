// HandlerProbe: lists the pointer handlers an item holds, which QML cannot reach (they sit in no list property), for the dev scan of hidden views.
#pragma once

#include <QtCore/qobject.h>
#include <QtCore/qvariant.h>
#include <QtQml/qqml.h>

// Dev only (shell/dev/input): `handlers(item)` returns one map per pointer
// handler among the item's QObject children, in declaration order:
// { handler, type ("HoverHandler", "TapHandler", ...), enabled, active,
// target }. A handler is a QObject whose class derives from
// QQuickPointerHandler, found by walking its meta-object's superclass
// names: QQuickPointerHandler's header is private, and this module links
// only public Qt API (docs/qt.md).
class HandlerProbe : public QObject
{
    Q_OBJECT
    QML_ELEMENT

public:
    explicit HandlerProbe(QObject *parent = nullptr);

    Q_INVOKABLE QVariantList handlers(QObject *item) const;
};
