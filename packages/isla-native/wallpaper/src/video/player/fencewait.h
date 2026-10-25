// FenceWait: one frame waiting on the GUI thread until its render is done, its explicit sync_file and the dmabuf's implicit write fence merged into one readable fd.
#pragma once

#include <QtCore/qobject.h>

#include <functional>

class QSocketNotifier;

// The render thread never waits on a fence: a frame reaches it only once
// `done` runs. One object per frame; destroying it drops the wait (the
// notifier is disabled first, so a later fd with the same number can never
// fire it). GUI thread.
class FenceWait : public QObject
{
    Q_OBJECT

public:
    // Takes `fence` (a sync_file, may be -1); `dmabuf` (not taken, may be
    // -1) adds its implicit write fence (DMA_BUF_IOCTL_EXPORT_SYNC_FILE),
    // where the kernel has it. Not pending() when both are already
    // signalled: the caller goes on at once, and `done` never runs.
    FenceWait(int fence, int dmabuf, std::function<void()> done, QObject *parent = nullptr);
    ~FenceWait() override;

    bool pending() const { return m_fd >= 0; }

private:
    int m_fd = -1;
    QSocketNotifier *m_watch = nullptr;
};
