//! Tests of the Drive preview servers: URLs, tokens, the TCP table, and
//! the servers' reuse, idle stop and stay while a client is connected,
//! against a shell rclone.

use std::ffi::OsString;
use std::net::{TcpListener, TcpStream};
use std::os::unix::fs::PermissionsExt;
use std::path::Path;
use std::time::Duration;

use super::super::rclone::Failure;
use super::child::{started_port, token};
use super::serve::{Servers, connected, encode_path};

#[test]
fn encodes_each_segment() {
    assert_eq!(encode_path("Movies/Aftersun (2022).mkv"), "Movies/Aftersun%20%282022%29.mkv");
    assert_eq!(encode_path("a-b_c.d~e/ç ü/100%#?&+"), "a-b_c.d~e/%C3%A7%20%C3%BC/100%25%23%3F%26%2B");
    assert_eq!(encode_path("x"), "x");
}

#[test]
fn tokens_are_32_hex_digits_and_new() {
    let (a, b) = (token().unwrap(), token().unwrap());
    assert_eq!(a.len(), 32);
    assert!(a.bytes().all(|c| c.is_ascii_hexdigit() && !c.is_ascii_uppercase()), "{a}");
    assert_ne!(a, b);
}

#[test]
fn reads_the_port_from_the_notice() {
    let line = "2026/11/03 10:00:00 NOTICE: Google drive root '': HTTP Server started on [http://127.0.0.1:35315/0123/]";
    assert_eq!(started_port(line), Some(35315));
    assert_eq!(started_port("NOTICE: x: HTTP Server started on [http://[::1]:8080/t/]"), Some(8080));
    assert_eq!(started_port("NOTICE: Serving remote control on http://127.0.0.1:5572/"), None);
}

#[test]
fn finds_established_connections_on_a_port() {
    let table = "  sl  local_address rem_address   st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode
   0: 0100007F:8A3B 00000000:0000 0A 00000000:00000000 00:00000000 00000000  1000        0 101 1 0 100 0 0 10 0
   1: 0100007F:1F90 0100007F:D2F0 01 00000000:00000000 00:00000000 00000000  1000        0 102 1 0 20 4 30 10 -1
   2: 0100007F:D2F0 0100007F:1F90 01 00000000:00000000 00:00000000 00000000  1000        0 103 1 0 20 4 30 10 -1
   3: 0100007F:2328 0100007F:C000 06 00000000:00000000 03:00000000 00000000     0        0 0 3 0
";
    // 0x1F90 = 8080 serves a client (row 2 is the client's end, on a port
    // no server listens on); 0x8A3B = 35387 only listens; 0x2328 = 9000
    // is in TIME_WAIT.
    assert!(connected(table, 8080));
    assert!(!connected(table, 35387));
    assert!(!connected(table, 9000));
    assert!(!connected(table, 80));
    assert!(!connected("", 8080));
}

/// A shell rclone in `dir`: `serve` prints the NOTICE line with its
/// `RCLONE_BASEURL` and port 4242 (or `$dir/port`) and waits; with
/// `$dir/signedOut` it fails as rclone does. Each start's arguments are
/// logged to `$dir/starts`.
fn fake(dir: &Path) -> OsString {
    let script = format!(
        r#"#!/bin/sh
echo "$@" >>{dir}/starts
if [ -e {dir}/signedOut ]; then
  echo "2026/11/03 10:00:00 CRITICAL: Failed to create file system for \"$3\": couldn't fetch token: invalid_grant: maybe token expired?" >&2
  exit 1
fi
port=4242
[ -e {dir}/port ] && port=$(cat {dir}/port)
echo $$ >{dir}/pid
echo "2026/11/03 10:00:00 NOTICE: Google drive root '': HTTP Server started on [http://127.0.0.1:$port$RCLONE_BASEURL/]" >&2
exec sleep 60
"#,
        dir = dir.display()
    );
    let bin = dir.join("rclone");
    std::fs::write(&bin, script).unwrap();
    std::fs::set_permissions(&bin, std::fs::Permissions::from_mode(0o755)).unwrap();
    bin.into_os_string()
}

fn starts(dir: &Path) -> Vec<String> {
    std::fs::read_to_string(dir.join("starts")).unwrap_or_default().lines().map(str::to_owned).collect()
}

mod servers;
