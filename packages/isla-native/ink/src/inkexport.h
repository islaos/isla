// InkExport: the flattened annotation (a grabToImage result) cropped, encoded to PNG and written off the GUI thread.
#pragma once

#include <QtCore/qobject.h>
#include <QtCore/qrect.h>
#include <QtCore/qstringlist.h>
#include <QtCore/qvariant.h>
#include <QtQml/qqml.h>

// write() hands the image to the global thread pool, which crops it,
// encodes it and writes each path through a temporary file renamed into
// place (missing folders are made). With `keep`, a path that already
// exists gets " 2", " 3", ... before its extension, so a shot taken the
// same second is never replaced; without it the file is replaced (the
// clipboard's copy). `written` comes back on the GUI thread with the
// paths really written, or ok false and the error. One write at a time:
// `busy`.
class InkExport : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    explicit InkExport(QObject *parent = nullptr);

    bool busy() const { return m_busy; }
    // `image` is ItemGrabResult.image; an empty `crop` keeps all of it.
    Q_INVOKABLE bool write(const QVariant &image, const QRect &crop, const QStringList &paths, bool keep);

signals:
    void busyChanged();
    void written(bool ok, const QStringList &paths, const QString &error);

private:
    bool m_busy = false;
};
