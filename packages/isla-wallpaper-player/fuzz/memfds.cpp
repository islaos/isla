// Fuzz target: real memfds of fuzzed sizes and seals (hugetlb ones too, skipped when the kernel has no hugetlbfs) through isSealedMemfd and isFrozenMemfd, and Buffers packets carrying them through buffersFit (Layout::from's check, Exact and Within), each against what it promises.
#include "targets.h"
#include "wallproto.h"

#include <cstring>
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>

using namespace wallproto;

namespace fuzz {

namespace {

constexpr size_t kHead = 16;
constexpr uint64_t kHugePage = 2u << 20;

uint32_t le32(const uint8_t *b)
{
    return uint32_t(b[0]) | uint32_t(b[1]) << 8 | uint32_t(b[2]) << 16 | uint32_t(b[3]) << 24;
}

// The memfd the head asks for: its length (sparse; whole huge pages on
// hugetlbfs) and the seals it could add. -1 when hugetlbfs is missing.
int makeMemfd(const uint8_t *head, bool huge, uint64_t *length)
{
    const int fd = memfd_create("fuzz-seal", MFD_CLOEXEC | MFD_ALLOW_SEALING | (huge ? MFD_HUGETLB : 0));
    if (fd < 0) {
        require(huge);
        return -1;
    }
    *length = le32(head + 1) % (1u << 30);
    if (huge)
        *length = *length / kHugePage * kHugePage;
    if (ftruncate(fd, off_t(*length)) != 0)
        *length = 0;
    int seals = 0;
    seals |= (head[0] & 1) != 0 ? F_SEAL_SHRINK : 0;
    seals |= (head[0] & 2) != 0 ? F_SEAL_WRITE : 0;
    seals |= (head[0] & 4) != 0 ? F_SEAL_GROW : 0;
    if (seals != 0)
        fcntl(fd, F_ADD_SEALS, seals); // hugetlbfs may refuse some: F_GET_SEALS tells
    return fd;
}

// The packet's size against the asked one, as buffersFit promises it.
bool sizeFits(const Packet &p, uint32_t width, uint32_t height, bool within)
{
    return within ? p.width >= 1 && p.height >= 1 && p.width <= width && p.height <= height
                  : p.width == width && p.height == height;
}

} // namespace

// The head: seals and kind (byte 0), the length (1-4), the bytes asked
// (5-8, or the length nudged by byte 9), the asked size (10-13); then a
// packet's bytes.
void memfds(const uint8_t *data, size_t size)
{
    if (size < kHead + sizeof(Packet))
        return;
    const bool huge = (data[0] & 8) != 0, within = (data[0] & 16) != 0;
    uint64_t length = 0;
    const int fd = makeMemfd(data, huge, &length);
    if (fd < 0)
        return; // no hugetlbfs here
    const uint64_t asked = (data[0] & 32) != 0 ? length + uint64_t(int8_t(data[9])) : le32(data + 5) % (1u << 30);
    const int seals = fcntl(fd, F_GET_SEALS);
    require(seals >= 0);
    // tmpfs only: a hugetlbfs memfd is never accepted, whatever its seals.
    const bool sealed = !huge && (seals & F_SEAL_SHRINK) != 0 && length >= asked;
    require(isSealedMemfd(fd, asked) == sealed);
    require(isFrozenMemfd(fd, asked) == (sealed && (seals & F_SEAL_WRITE) != 0));
    Packet p;
    std::memcpy(&p, data + kHead, sizeof p);
    const uint32_t width = 1 + data[10] % 64 * 256 + data[11], height = 1 + data[12] % 64 * 256 + data[13];
    const bool fits = sizeFits(p, width, height, within);
    require(buffersFit(p, nullptr, 0, width, height, within) == fits);
    const bool held = isSealedMemfd(fd, uint64_t(p.stride) * p.height * p.index);
    // A memfd is never a dmabuf; as a memfd it must hold every slot.
    require(buffersFit(p, &fd, 1, width, height, within) == (fits && p.mode != TransportDmabuf && held));
    close(fd);
}

} // namespace fuzz
