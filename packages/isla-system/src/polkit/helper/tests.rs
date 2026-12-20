//! The socket handshake against a fake socket-activated helper.

use super::*;

/// The socket-activated helper hears the user, then the cookie, then
/// the response, one line each, and its lines come back tagged.
#[test]
fn the_socket_handshake_is_libpolkits() {
    use std::io::BufRead;
    use std::os::unix::net::UnixListener;

    let dir = std::env::temp_dir().join(format!("isla-polkit-socket-{}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let path = dir.join("agent-helper.socket");
    let listener = UnixListener::bind(&path).unwrap();
    let helper = std::thread::spawn(move || {
        let (stream, _) = listener.accept().unwrap();
        let mut lines = std::io::BufReader::new(stream.try_clone().unwrap()).lines();
        let mut heard = Vec::new();
        for _ in 0..2 {
            heard.push(lines.next().unwrap().unwrap());
        }
        (&stream).write_all(b"PAM_PROMPT_ECHO_OFF Password: \n").unwrap();
        heard.push(lines.next().unwrap().unwrap());
        (&stream).write_all(b"SUCCESS\n").unwrap();
        heard
    });
    let (feed, inputs) = std::sync::mpsc::channel();
    let mut session = start(connect(&path, "alice").unwrap(), "cookie-1", 7, feed).unwrap();
    let prompt = lines::Line::Prompt { text: "Password: ".into(), echo: false };
    assert!(matches!(inputs.recv().unwrap(), Input::Line(7, line) if line == prompt));
    session.respond("hunter2").unwrap();
    assert!(matches!(inputs.recv().unwrap(), Input::Line(7, lines::Line::Success)));
    assert_eq!(helper.join().unwrap(), ["alice", "cookie-1", "hunter2"]);
    drop(session);
    let _ = std::fs::remove_dir_all(dir);
}
