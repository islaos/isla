// A memfd of frame slots, sealed against resizing, mapped for the player to write.
#pragma once

#include <cstddef>
#include <cstdint>

namespace player {

class Slots
{
public:
    Slots() = default;
    ~Slots();
    Slots(const Slots &) = delete;
    Slots &operator=(const Slots &) = delete;

    // `count` slots of `stride` * `height` bytes; false when the memfd
    // could not be made, sized, sealed or mapped.
    bool create(uint32_t count, uint32_t stride, uint32_t height);
    int fd() const { return m_fd; }
    uint8_t *slot(uint32_t index) const { return m_data + size_t(index) * m_slotBytes; }
    size_t slotBytes() const { return m_slotBytes; }

private:
    int m_fd = -1;
    uint8_t *m_data = nullptr;
    size_t m_slotBytes = 0;
    size_t m_bytes = 0;
};

} // namespace player
