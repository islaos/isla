// A memfd of frame slots, sealed against resizing, mapped for the player to write; View's one slot then sealed against writes too.
#pragma once

#include <cstddef>
#include <cstdint>

namespace player {

class Slots
{
public:
    // Now: the seals close at once (Play and Watch write their slots
    // after sending them). Later: freeze() closes them.
    enum class Seal { Now, Later };

    Slots() = default;
    ~Slots();
    Slots(const Slots &) = delete;
    Slots &operator=(const Slots &) = delete;

    // `count` slots of `stride` * `height` bytes; false when the memfd
    // could not be made, sized, sealed or mapped.
    bool create(uint32_t count, uint32_t stride, uint32_t height, Seal seal = Seal::Now);
    // Seal::Later, once drawn: unmapped, then sealed against writes and
    // further seals, so Isla's mapping shows what was drawn and nothing
    // else. False when the seals do not hold.
    bool freeze();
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
