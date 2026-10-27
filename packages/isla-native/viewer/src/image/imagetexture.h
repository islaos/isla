// ImageTexture: ViewImage's texture provider, the texture its node shows, for ViewMinimap to draw without a copy; and its clean-up on the render thread.
#pragma once

#include <QtCore/qrunnable.h>
#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsgtextureprovider.h>

// Render thread: set from ViewImage's updatePaintNode, read by consumers
// in their node's preprocess (after every item synced), so a texture
// that changed this frame is never read stale.
class ImageTexture : public QSGTextureProvider
{
public:
    QSGTexture *texture() const override { return m_texture; }
    void set(QSGTexture *texture)
    {
        if (m_texture == texture)
            return;
        m_texture = texture;
        emit textureChanged();
    }

    // Deletes `provider` on `window`'s render thread (now, without one).
    static void release(ImageTexture *provider, QQuickWindow *window)
    {
        if (!provider)
            return;
        if (!window) {
            delete provider;
            return;
        }
        struct Job : QRunnable
        {
            explicit Job(ImageTexture *p) : provider(p) {}
            void run() override { delete provider; }
            ImageTexture *provider;
        };
        window->scheduleRenderJob(new Job(provider), QQuickWindow::NoStage);
    }

private:
    QSGTexture *m_texture = nullptr;
};
