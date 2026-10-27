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
// `busy`. A non-empty `expect` (an identityOf() taken when the file was
// saved) is checked against paths[0] right before its rename: a mismatch
// leaves the target untouched and fails with "the file changed since it
// was saved".
class InkExport : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    explicit InkExport(QObject *parent = nullptr);

    bool busy() const { return m_busy; }
    // `image` is ItemGrabResult.image; an empty `crop` keeps all of it.
    Q_INVOKABLE bool write(const QVariant &image, const QRect &crop, const QStringList &paths, bool keep,
                           const QString &expect = QString());
    // "dev:ino:size:mtime_ns" of a regular file (symlinks not followed), else "".
    Q_INVOKABLE QString identityOf(const QString &path);

signals:
    void busyChanged();
    void written(bool ok, const QStringList &paths, const QString &error);

private:
    bool m_busy = false;
};
