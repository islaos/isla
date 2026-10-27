// A memfd of frame slots: sized once, sealed so Isla's mapping never faults, mapped read-write here; View's frozen against writes once drawn.
#include "memfd.h"

#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>

namespace player {

Slots::~Slots()
{
    if (m_data)
        munmap(m_data, m_bytes);
    if (m_fd >= 0)
        close(m_fd);
}

bool Slots::create(uint32_t count, uint32_t stride, uint32_t height, Seal seal)
{
    m_slotBytes = size_t(stride) * height;
    m_bytes = m_slotBytes * count;
    const int seals = F_SEAL_SHRINK | F_SEAL_GROW | (seal == Seal::Now ? F_SEAL_SEAL : 0);
    m_fd = memfd_create("isla-wallpaper-frames", MFD_CLOEXEC | MFD_ALLOW_SEALING);
    if (m_fd < 0 || ftruncate(m_fd, off_t(m_bytes)) != 0 || fcntl(m_fd, F_ADD_SEALS, seals) != 0)
        return false;
    void *data = mmap(nullptr, m_bytes, PROT_READ | PROT_WRITE, MAP_SHARED, m_fd, 0);
    if (data == MAP_FAILED)
        return false;
    m_data = static_cast<uint8_t *>(data);
    return true;
}

bool Slots::freeze()
{
    // F_SEAL_WRITE fails while a writable shared mapping exists.
    if (m_data)
        munmap(m_data, m_bytes);
    m_data = nullptr;
    return fcntl(m_fd, F_ADD_SEALS, F_SEAL_WRITE | F_SEAL_SEAL) == 0;
}

} // namespace player
