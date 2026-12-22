// Tests of the preview servers' reuse, idle stop and start failures.

use super::*;

#[test]
fn one_server_per_remote_reused_until_idle() {
    let dir = tempfile::tempdir().unwrap();
    let servers = Servers::new(fake(dir.path()), Duration::from_millis(300));
    let base = servers.base("gdrive-pessoal").unwrap();
    let token = base.strip_prefix("http://127.0.0.1:4242/").and_then(|t| t.strip_suffix('/')).unwrap();
    assert_eq!(token.len(), 32);
    // The token is in the environment, never in the arguments.
    let args = "serve http gdrive-pessoal: --addr 127.0.0.1:0 --read-only --vfs-cache-mode off";
    assert_eq!(starts(dir.path()), [args]);
    assert_eq!(servers.base("gdrive-pessoal").unwrap(), base);
    assert_ne!(servers.base("gdrive-trabalho").unwrap(), base);
    assert_eq!(starts(dir.path()).len(), 2);
    // Used again just now: the reaper keeps it.
    assert_eq!(servers.base("gdrive-pessoal").unwrap(), base);
    servers.reap();
    assert!(servers.running("gdrive-pessoal"));
    std::thread::sleep(Duration::from_millis(400));
    servers.reap();
    assert!(!servers.running("gdrive-pessoal") && !servers.running("gdrive-trabalho"));
    // The next URL starts a new server with a new token.
    let again = servers.base("gdrive-pessoal").unwrap();
    assert_ne!(again, base);
    assert_eq!(starts(dir.path()).len(), 3);
}

#[test]
fn a_server_with_a_client_connected_stays() {
    let dir = tempfile::tempdir().unwrap();
    // The fake's port is a real listener here, so the kernel's table shows
    // the connection on it.
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let port = listener.local_addr().unwrap().port();
    std::fs::write(dir.path().join("port"), port.to_string()).unwrap();
    let servers = Servers::new(fake(dir.path()), Duration::from_millis(500));
    assert!(servers.base("r").unwrap().starts_with(&format!("http://127.0.0.1:{port}/")));
    let client = TcpStream::connect(("127.0.0.1", port)).unwrap();
    let served = listener.accept().unwrap();
    std::thread::sleep(Duration::from_millis(600));
    servers.reap();
    assert!(servers.running("r"), "a playing video's server stopped");
    // Closed: idle again from the last time it was seen connected.
    drop((client, served));
    std::thread::sleep(Duration::from_millis(100));
    servers.reap();
    assert!(servers.running("r"));
    std::thread::sleep(Duration::from_millis(600));
    servers.reap();
    assert!(!servers.running("r"));
}

#[test]
fn a_dead_server_starts_again() {
    let dir = tempfile::tempdir().unwrap();
    let servers = Servers::new(fake(dir.path()), Duration::from_secs(600));
    let first = servers.base("r").unwrap();
    let pid: i32 = std::fs::read_to_string(dir.path().join("pid")).unwrap().trim().parse().unwrap();
    // SAFETY: plain syscall on the fake server's pid.
    unsafe { libc::kill(pid, libc::SIGKILL) };
    std::thread::sleep(Duration::from_millis(100));
    assert!(!servers.running("r"));
    let second = servers.base("r").unwrap();
    assert_ne!(second, first);
    assert!(servers.running("r"));
    assert_eq!(starts(dir.path()).len(), 2);
}

#[test]
fn a_failed_start_is_classified() {
    let dir = tempfile::tempdir().unwrap();
    let servers = Servers::new(fake(dir.path()), Duration::from_secs(600));
    std::fs::write(dir.path().join("signedOut"), "").unwrap();
    assert_eq!(servers.base("r"), Err(Failure::SignedOut));
    assert!(!servers.running("r"));
}
