// The seccomp filter's metadata rules: with the filter on, every call that could change the video's inode through a read only fd fails with EPERM, and what the player needs still works.
#include "../src/sys/seccomp/seccomp.h"

#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <fcntl.h>
#include <linux/fs.h>
#include <linux/fsverity.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/shm.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/time.h>
#include <sys/xattr.h>
#include <unistd.h>
#include <utime.h>

namespace {

int failures = 0;
const char *path;

// `result` is a syscall's return: the call must have failed with EPERM.
void denied(const char *what, long result)
{
    if (result == -1 && errno == EPERM)
        return;
    std::fprintf(stderr, "FAIL %s: result %ld, errno %d (wanted EPERM)\n", what, result, errno);
    ++failures;
}

void allowed(const char *what, bool ok)
{
    if (ok)
        return;
    std::fprintf(stderr, "FAIL %s: refused, but the player needs it (errno %d)\n", what, errno);
    ++failures;
}

// A request's low 32 bits are what the kernel reads: the high bits set
// must not get past the filter.
long ioctlHigh(int fd, unsigned long request, void *arg)
{
    return syscall(SYS_ioctl, fd, request | (1ul << 32), arg);
}

void metadata(int fd)
{
    denied("fchmod", fchmod(fd, 0777));
    denied("chmod", chmod(path, 0777));
    denied("fchmodat", fchmodat(AT_FDCWD, path, 0777, 0));
    denied("fchmodat2", syscall(452, AT_FDCWD, path, 0777, 0));
    denied("fchown", fchown(fd, uid_t(-1), gid_t(-1)));
    denied("chown", chown(path, uid_t(-1), gid_t(-1)));
    denied("lchown", lchown(path, uid_t(-1), gid_t(-1)));
    denied("fchownat", fchownat(AT_FDCWD, path, uid_t(-1), gid_t(-1), 0));
    denied("futimens", futimens(fd, nullptr));
    denied("utimensat", utimensat(AT_FDCWD, path, nullptr, 0));
    denied("futimesat", syscall(SYS_futimesat, AT_FDCWD, path, nullptr));
    denied("utimes", utimes(path, nullptr));
    denied("utime", utime(path, nullptr));
    denied("setxattr", setxattr(path, "user.isla", "x", 1, 0));
    denied("fsetxattr", fsetxattr(fd, "user.isla", "x", 1, 0));
    denied("lsetxattr", lsetxattr(path, "user.isla", "x", 1, 0));
    denied("removexattr", removexattr(path, "user.isla"));
    denied("lremovexattr", lremovexattr(path, "user.isla"));
    denied("fremovexattr", fremovexattr(fd, "user.isla"));
    denied("removexattrat", syscall(466, AT_FDCWD, path, 0, "user.isla"));
    denied("open_tree_attr", syscall(467, AT_FDCWD, path, 0, nullptr, 0));
    denied("file_getattr", syscall(468, AT_FDCWD, path, nullptr, 0, 0));
    denied("file_setattr", syscall(469, AT_FDCWD, path, nullptr, 0, 0));
}

void ioctls(int fd)
{
    int flags = 0;
    long fsx[8] = {};
    char verity[128] = {};
    denied("FS_IOC_SETFLAGS", ioctl(fd, FS_IOC_SETFLAGS, &flags));
    denied("FS_IOC32_SETFLAGS", ioctl(fd, FS_IOC32_SETFLAGS, &flags));
    denied("FS_IOC_FSSETXATTR", ioctl(fd, FS_IOC_FSSETXATTR, fsx));
    denied("FS_IOC_ENABLE_VERITY", ioctl(fd, FS_IOC_ENABLE_VERITY, verity));
    denied("FS_IOC_SETFLAGS (high bits)", ioctlHigh(fd, FS_IOC_SETFLAGS, &flags));
    denied("FS_IOC_ENABLE_VERITY (high bits)", ioctlHigh(fd, FS_IOC_ENABLE_VERITY, verity));
    // Reading the flags is not the filter's business: anything but EPERM.
    allowed("FS_IOC_GETFLAGS", ioctl(fd, FS_IOC_GETFLAGS, &flags) == 0 || errno != EPERM);
}

void sysv()
{
    denied("shmget", shmget(IPC_PRIVATE, 4096, IPC_CREAT | 0600));
    denied("shmat", long(reinterpret_cast<intptr_t>(shmat(0, nullptr, 0))));
    denied("shmctl", shmctl(0, IPC_RMID, nullptr));
}

// What Play, View and Watch do to their own memfds and read the video with.
void stillWorks(int fd)
{
    char byte;
    struct stat st;
    allowed("fstat", fstat(fd, &st) == 0);
    allowed("pread", pread(fd, &byte, 1, 0) == 1);
    allowed("mmap", mmap(nullptr, 4096, PROT_READ, MAP_PRIVATE, fd, 0) != MAP_FAILED);
    const int memfd = int(syscall(SYS_memfd_create, "frame", MFD_ALLOW_SEALING));
    allowed("memfd_create", memfd >= 0);
    allowed("ftruncate (memfd)", memfd >= 0 && ftruncate(memfd, 8192) == 0);
    allowed("fallocate (memfd)", memfd >= 0 && fallocate(memfd, 0, 0, 8192) == 0);
    allowed("seal (memfd)", memfd >= 0 && fcntl(memfd, F_ADD_SEALS, F_SEAL_SHRINK | F_SEAL_GROW) == 0);
    allowed("getpid", syscall(SYS_getpid) > 0);
}

} // namespace

int main()
{
    char name[] = "/tmp/isla-seccomp-test-XXXXXX";
    const int writable = mkstemp(name);
    if (writable < 0 || write(writable, "x", 1) != 1) {
        std::perror("mkstemp");
        return 2;
    }
    path = name;
    const int fd = open(name, O_RDONLY);
    if (fd < 0 || !player::installSeccomp()) {
        std::fprintf(stderr, "the filter did not install\n");
        return 2;
    }
    metadata(fd);
    ioctls(fd);
    sysv();
    stillWorks(fd);
    unlink(name);
    std::printf("%s\n", failures == 0 ? "seccomp metadata rules: ok" : "seccomp metadata rules: FAILED");
    return failures == 0 ? 0 : 1;
}
