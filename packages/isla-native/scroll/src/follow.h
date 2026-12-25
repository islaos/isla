// follow: finding an object's property by name, reading it as a real and connecting its notify signal to a slot.
#pragma once

#include <QtCore/qmetaobject.h>
#include <QtCore/qobject.h>
#include <QtCore/qstring.h>

namespace follow {

// The property `name` of `source`, invalid when either is missing.
inline QMetaProperty property(const QObject *source, const QString &name)
{
    if (!source)
        return {};
    const QMetaObject *meta = source->metaObject();
    const int index = meta->indexOfProperty(name.toUtf8().constData());
    return index < 0 ? QMetaProperty() : meta->property(index);
}

inline qreal read(const QObject *source, const QMetaProperty &property)
{
    return property.isValid() ? property.read(source).toReal() : 0;
}

// Connects the property's notify signal to `receiver`'s slot `slot` (a
// normalized signature such as "sourceMoved()"); empty when it has none.
inline QMetaObject::Connection connect(const QObject *source, const QMetaProperty &property, const QObject *receiver,
                                       const char *slot)
{
    if (!source || !property.hasNotifySignal())
        return {};
    const QMetaObject *meta = receiver->metaObject();
    const QMetaMethod target = meta->method(meta->indexOfSlot(slot));
    return QObject::connect(source, property.notifySignal(), receiver, target);
}

} // namespace follow
