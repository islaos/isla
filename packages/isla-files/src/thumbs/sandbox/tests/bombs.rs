// Tests of a missing bubblewrap and hostile tools.

use super::*;

/// No bubblewrap at all: no thumbnail, and no fail marker for the file.
#[test]
fn missing_bubblewrap_is_a_skip() {
    let sandbox =
        Sandbox { bwrap: PathBuf::from("/nonexistent/bwrap"), jail: PathBuf::from("/jail"), lead: vec![] };
    let input = tempfile::NamedTempFile::new().unwrap();
    let budget = Deadline::per_file();
    let job = job("bash", &[], input.path(), &budget);
    assert!(matches!(sandbox.run(&job), Err(Failure::Skip(_))));
}

/// A hostile tool that tries to run another program by an absolute path
/// (which passes the filter: the kernel ignores the fd), to map 8 GB of
/// shared memory, to get System V shared memory and to start threads
/// until it cannot.
const BOMB: &str = r#"
import ctypes, mmap, os, sys, threading
libc = ctypes.CDLL(None, use_errno=True)
def attempt(name, call):
    try:
        call()
        print(name + ":allowed")
    except OSError:
        print(name + ":denied")
def execveat():
    path = sys.argv[1].encode()
    argv = (ctypes.c_char_p * 2)(path, None)
    envp = (ctypes.c_char_p * 1)(None)
    libc.syscall(322, int(sys.argv[2]), path, argv, envp, 0x1000)
    raise OSError(ctypes.get_errno(), "execveat")
def shared():
    mmap.mmap(-1, 8 << 30, flags=mmap.MAP_SHARED)
def shm():
    if libc.shmget(0, 1 << 20, 0o1600) < 0:
        raise OSError(ctypes.get_errno(), "shmget")
attempt("execveat", execveat)
attempt("shared", shared)
attempt("shm", shm)
gate, started = threading.Event(), 0
try:
    for _ in range(4096):
        threading.Thread(target=gate.wait, daemon=True).start()
        started += 1
except RuntimeError:
    pass
print("threads:" + ("capped" if 0 < started < 64 else str(started)))
gate.set()
"#;

#[test]
#[ignore = "needs bubblewrap, user namespaces and python3: the isla-files-sandbox check"]
fn stub_tool_cannot_exec_or_exhaust() {
    let input = tempfile::NamedTempFile::new().unwrap();
    let other = on_path("true").expect("coreutils");
    let fd = TOOL_FD.to_string();
    let budget = Deadline::per_file();
    let out = job("python3", &["-c", BOMB, other.to_str().unwrap(), &fd], input.path(), &budget).run();
    let Ok(out) = out else { panic!("the stub did not run") };
    let out = String::from_utf8_lossy(&out);
    assert_eq!(
        out.lines().collect::<Vec<_>>(),
        ["execveat:denied", "shared:denied", "shm:denied", "threads:capped"]
    );
}
