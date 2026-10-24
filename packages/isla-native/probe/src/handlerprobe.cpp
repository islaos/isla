// HandlerProbe: lists the pointer handlers an item holds, read from its QObject children by class name, for the dev scan of hidden views.
#include "handlerprobe.h"

#include <QtCore/qmetaobject.h>
#include <QtCore/qvariantmap.h>

namespace {

bool isPointerHandler(const QMetaObject *meta)
{
    for (; meta; meta = meta->superClass()) {
        if (qstrcmp(meta->className(), "QQuickPointerHandler") == 0)
            return true;
    }
    return false;
}

// The QML name: QQuickHoverHandler becomes HoverHandler; a QML subtype
// (VolumeWheel_QMLTYPE_12) keeps its own name up to the suffix.
QString typeName(const QMetaObject *meta)
{
    QString name = QString::fromLatin1(meta->className());
    const qsizetype suffix = name.indexOf(QLatin1String("_QML"));
    if (suffix > 0)
        name.truncate(suffix);
    if (name.startsWith(QLatin1String("QQuick")))
        name.remove(0, 6);
    return name;
}

} // namespace

HandlerProbe::HandlerProbe(QObject *parent)
    : QObject(parent)
{
}

QVariantList HandlerProbe::handlers(QObject *item) const
{
    QVariantList out;
    if (!item)
        return out;
    for (QObject *child : item->children()) {
        const QMetaObject *meta = child->metaObject();
        if (!isPointerHandler(meta))
            continue;
        QVariantMap entry;
        entry.insert(QStringLiteral("handler"), QVariant::fromValue(child));
        entry.insert(QStringLiteral("type"), typeName(meta));
        entry.insert(QStringLiteral("enabled"), child->property("enabled"));
        entry.insert(QStringLiteral("active"), child->property("active"));
        entry.insert(QStringLiteral("target"), child->property("target"));
        out.append(entry);
    }
    return out;
}
