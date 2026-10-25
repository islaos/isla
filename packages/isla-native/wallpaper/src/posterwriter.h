// PosterWriter: a still of a moving wallpaper, grabbed from its item and written as a PNG off the GUI thread.
#pragma once

#include <QtCore/qobject.h>
#include <QtCore/qsize.h>
#include <QtQml/qqml.h>

#include <QtQuick/qquickitem.h>

// A poster is what stands for a moving wallpaper wherever a still is read:
// matugen's palette image, the lock screen's blurred backdrop, the picker.
// Its file is $XDG_CACHE_HOME/isla/wallpaper/posters/<sha256 of key>.png;
// the key names everything the picture depends on (the shader, light or
// dark, the size), so an existing file is reused as it is. save() grabs
// `item` at `size` device pixels on its window's next frame (QQuickItem::
// grabToImage), then encodes and writes the PNG on Qt's thread pool
// through QSaveFile, renamed into place, so a reader never sees half a
// file. One write per path for the whole process: a second writer on a
// path in flight (two outputs of one size) waits for the first's result.
class PosterWriter : public QObject
{
    Q_OBJECT
    QML_ELEMENT

public:
    explicit PosterWriter(QObject *parent = nullptr);

    Q_INVOKABLE QString pathFor(const QString &key) const;
    // Emits saved(key, path) once the file exists (at once, queued, when it
    // already does), else failed(key). A path already on its way is not
    // grabbed twice; if the item grabbing it goes first, a waiter grabs.
    Q_INVOKABLE void save(QQuickItem *item, const QString &key, const QSize &size);

signals:
    void saved(const QString &key, const QString &path);
    void failed(const QString &key);

private:
    static void finish(const QString &key, const QString &path, bool ok);
    static void abandon(const QString &key, const QString &path);
};
