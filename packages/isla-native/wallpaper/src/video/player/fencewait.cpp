// FenceWait: the implicit fence exported from the dmabuf, merged with the explicit one, polled once, then watched by a notifier that is disabled before it goes.
#include "fencewait.h"

#include <QtCore/qsocketnotifier.h>

#include <cstring>
#include <linux/dma-buf.h>
#include <linux/sync_file.h>
#include <poll.h>
#include <sys/ioctl.h>
#include <unistd.h>

namespace {

// The fences a reader of `dmabuf` must wait for (its writers), or -1.
int implicitFence(int dmabuf)
{
    if (dmabuf < 0)
        return -1;
    dma_buf_export_sync_file e = {};
    e.flags = DMA_BUF_SYNC_READ;
    e.fd = -1;
    return ioctl(dmabuf, DMA_BUF_IOCTL_EXPORT_SYNC_FILE, &e) == 0 ? e.fd : -1;
}

// One sync_file signalled when both are; takes both. -1 when neither.
int merge(int a, int b)
{
    if (a < 0 || b < 0)
        return a >= 0 ? a : b;
    sync_merge_data m = {};
    std::strncpy(m.name, "isla-video", sizeof m.name - 1);
    m.fd2 = b;
    const bool ok = ioctl(a, SYNC_IOC_MERGE, &m) == 0;
    close(b);
    if (!ok)
        return a; // the explicit fence alone, as before the merge
    close(a);
    return m.fence;
}

bool signaled(int fd)
{
    pollfd p = {fd, POLLIN, 0};
    return poll(&p, 1, 0) == 1;
}

} // namespace

FenceWait::FenceWait(int fence, int dmabuf, std::function<void()> done, QObject *parent) : QObject(parent)
{
    m_fd = merge(fence, implicitFence(dmabuf));
    if (m_fd >= 0 && signaled(m_fd)) {
        close(m_fd);
        m_fd = -1;
    }
    if (m_fd < 0)
        return;
    m_watch = new QSocketNotifier(m_fd, QSocketNotifier::Read, this);
    connect(m_watch, &QSocketNotifier::activated, this, [this, done] {
        m_watch->setEnabled(false);
        done();
    });
}

FenceWait::~FenceWait()
{
    if (m_watch) {
        m_watch->setEnabled(false);
        m_watch->deleteLater();
        m_watch->setParent(nullptr);
    }
    if (m_fd >= 0)
        close(m_fd);
}
