//! Tests of rclone's log lines, error classification and the process
//! plumbing (through a fake rclone script).

use std::os::unix::fs::PermissionsExt;
use std::path::PathBuf;

use super::log::plain;
use super::{Ended, Failure, LogLine, classify, output_in, run_logged_in};

const STATS: &str = r#"{"level":"notice","msg":"\nTransferred: 2.861 MiB / 2.861 MiB, 100%, 0 B/s, ETA -\nTransferred: 2 / 2, 100%\n","source":"accounting/stats.go:482","stats":{"bytes":3000003,"checks":0,"deletedDirs":0,"deletes":1,"elapsedTime":1.2,"errors":0,"eta":null,"fatalError":false,"renames":0,"retryError":false,"speed":0,"totalBytes":3000003,"totalChecks":0,"totalTransfers":2,"transferTime":0.5,"transfers":2,"transferring":[{"bytes":1000,"eta":3,"group":"global_stats","name":"Fotos/a.jpg","percentage":40,"size":2500,"speed":512.6,"speedAvg":500}]},"time":"2026-11-03T03:00:01.000000-03:00"}"#;

fn failure(text: &str) -> Failure {
    classify(&[text.to_owned()], text)
}

#[test]
fn parses_stats_lines() {
    let line = LogLine::parse(STATS);
    assert_eq!(line.level, "notice");
    let stats = line.stats.expect("stats");
    assert_eq!((stats.bytes, stats.total_bytes, stats.files, stats.total_files), (3000003, 3000003, 2, 2));
    assert_eq!((stats.speed, stats.eta, stats.deletes), (0, 0, 1));
    assert_eq!(stats.transferring.len(), 1);
    let t = &stats.transferring[0];
    assert_eq!((t.name.as_str(), t.size, t.bytes, t.speed), ("Fotos/a.jpg", 2500, 1000, 513));
    let wire = serde_json::to_value(&stats).unwrap();
    assert_eq!(wire["totalBytes"], 3000003);
    assert_eq!(wire["totalFiles"], 2);
    assert!(wire.get("deletes").is_none());
    assert!(!LogLine::parse(STATS).is_error());
}

#[test]
fn reads_dry_run_and_plain_lines() {
    let copy = LogLine::parse(
        r#"{"level":"notice","msg":"Skipped copy as --dry-run is set (size 1.234Ki)","object":"a/b.txt","objectType":"*local.Object","size":1264,"skipped":"copy"}"#,
    );
    assert_eq!((copy.skipped(), copy.object(), copy.size()), ("copy", "a/b.txt", 1264));
    let old = LogLine::parse(
        r#"{"level":"notice","msg":"Skipped delete as --dry-run is set (size 10)","object":"x"}"#,
    );
    assert_eq!(old.skipped(), "delete");
    assert_eq!(
        plain("2026/11/03 10:00:00 ERROR : a.txt: Failed to copy: boom"),
        ("error".into(), "a.txt: Failed to copy: boom".into())
    );
    assert_eq!(
        plain("2026/11/03 10:00:00 NOTICE: Waiting for code..."),
        ("notice".into(), "Waiting for code...".into())
    );
    assert_eq!(
        plain("Failed to lsjson: directory not found"),
        (String::new(), "Failed to lsjson: directory not found".into())
    );
    assert!(LogLine::parse("Failed to lsjson: directory not found").is_error());
    assert!(!LogLine::parse("2026/11/03 10:00:00 NOTICE: Got code").is_error());
}

#[test]
fn classifies_errors() {
    let signed_out = r#"couldn't fetch token: invalid_grant: maybe token expired? - try refreshing with "rclone config reconnect gdrive-pessoal:""#;
    assert_eq!(failure(signed_out), Failure::SignedOut);
    assert_eq!(
        failure("oauth2: cannot fetch token: 401 Unauthorized unauthorized_client"),
        Failure::SignedOut
    );
    assert_eq!(failure("Token has been expired or revoked."), Failure::SignedOut);
    for offline in [
        r#"Get "https://www.googleapis.com/drive/v3/files": dial tcp: lookup www.googleapis.com: no such host"#,
        "connect: network is unreachable",
        "read tcp 10.0.0.2:5000: i/o timeout",
        "net/http: TLS handshake timeout",
        "couldn't fetch token: Post \"https://oauth2.googleapis.com/token\": dial tcp: connection refused",
    ] {
        assert_eq!(failure(offline), Failure::Offline, "{offline}");
    }
    let limit =
        "Received upload limit error: googleapi: Error 403: User rate limit exceeded., userRateLimitExceeded";
    assert_eq!(failure(limit), Failure::UploadLimit);
    assert_eq!(failure("googleapi: Error 403: uploadLimitExceeded"), Failure::UploadLimit);
    assert_eq!(failure("--max-delete threshold reached"), Failure::TooManyDeletes);
    // `copyto --max-transfer 64Mi --cutoff-mode hard` past the limit (exit 8).
    let cut = "big.pdf: Failed to copy: max transfer limit reached as set by --max-transfer";
    assert_eq!(failure(cut), Failure::TooBig);
    assert_eq!(Failure::TooBig.to_string(), "drive:tooBig");
    let other = failure("Failed to lsjson: error in ListJSON: directory not found");
    assert_eq!(other, Failure::Error("Failed to lsjson: error in ListJSON: directory not found".into()));
    assert_eq!(Failure::SignedOut.to_string(), "drive:signedOut");
    assert_eq!(Failure::Offline.to_string(), "drive:offline");
    assert_eq!(Failure::UploadLimit.to_string(), "drive:uploadLimit");
    assert_eq!(other.to_string(), "Failed to lsjson: error in ListJSON: directory not found");
    assert_eq!((other.reason(), Failure::TooManyDeletes.reason()), ("error", "tooManyDeletes"));
}

mod process;
