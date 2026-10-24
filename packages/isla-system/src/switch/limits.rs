//! Tests of the switch socket's limits: a long log tail keeps its last
//! line, a long head is cut, and silent connections give up their slots.

use std::io::Read;
use std::os::unix::net::UnixStream;

use super::listen::Slots;
use super::nix::clean_error;

#[test]
fn a_long_log_tail_keeps_its_last_line_whole() {
    let mut msg = String::from(
        "\u{1b}[31;1merror:\u{1b}[0m Cannot build '/nix/store/yffzgs66kcicwp1iyq41ibl6l7la2fxi-isla-leaf.drv'.\n",
    );
    msg.push_str("       Reason: builder failed with exit code 2.\n       Last 25 log lines:\n");
    for i in 1..25 {
        msg.push_str(&format!("       > {} compiling unit {i}\n", "x".repeat(40)));
    }
    msg.push_str("       > src/main.c:41: error: 'socket_path' undeclared (first use in this function)\n");
    msg.push_str("       For full logs, run:\n         nix log /nix/store/yffzgs66kcicwp1iyq41ibl6l7la2fxi-isla-leaf.drv\n");
    let lines: Vec<String> = clean_error(&msg).lines().map(String::from).collect();
    assert_eq!(
        lines,
        [
            "Cannot build 'isla-leaf.drv'.",
            "Reason: builder failed with exit code 2.",
            "Last 25 log lines:",
            "> src/main.c:41: error: 'socket_path' undeclared (first use in this function)",
        ]
    );
}

#[test]
fn a_long_head_is_cut_but_the_tail_still_shows() {
    let msg = format!("{}\nLast 3 log lines:\n> one\n> two\n> the real failure", "y".repeat(900));
    let text = clean_error(&msg);
    assert!(text.ends_with("\nLast 3 log lines:\n> the real failure"), "{text}");
    assert_eq!(text.lines().next().unwrap().chars().count(), 600);
}

#[test]
fn silent_connections_give_their_slot_to_a_new_one() {
    let mut slots = Slots::default();
    let mut peers = Vec::new();
    for id in 1..=8 {
        let (ours, theirs) = UnixStream::pair().unwrap();
        assert!(slots.admit(id, &ours));
        peers.push((ours, theirs));
    }
    // Connection 1 sent only a newline; 2 sent a nix line and joined.
    slots.joined(2);
    let (nix, _theirs) = UnixStream::pair().unwrap();
    assert!(slots.admit(9, &nix), "the oldest silent one makes room");
    let mut buf = [0u8; 1];
    assert_eq!(peers[0].0.try_clone().unwrap().read(&mut buf).unwrap(), 0, "1 was shut down");
    for id in 3..=8 {
        slots.joined(id);
    }
    slots.joined(9);
    let (late, _theirs) = UnixStream::pair().unwrap();
    assert!(!slots.admit(10, &late), "every slot belongs to a writer that joined");
    slots.left(1);
    assert!(!slots.admit(11, &late), "an evicted reader leaving frees nothing twice");
    slots.left(3);
    assert!(slots.admit(12, &late));
}
