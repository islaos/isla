//! Tests for avahi-browse parsing and DNS label unescaping.

use super::super::avahi::{Scanner, parse_avahi, unescape_dns};

// Shaped like a real device's output, with made-up identifiers.
const AVAHI: &str = r#"+;wlan0;IPv6;Acme\032Scan\0322000\032\091ABC123\093;_uscan._tcp;local
+;wlan0;IPv4;Acme\032Scan\0322000\032\091ABC123\093;_uscan._tcp;local
=;eth0;IPv6;Acme\032Scan\0322000\032\091ABC123\093;_uscan._tcp;local;ACME000000000000.local;fe80::1234:5678:9abc:def0;8080;"duplex=F" "is=platen" "cs=binary,color,grayscale" "rs=eSCL" "representation=images/printer.png" "UUID=00000000-0000-4000-8000-000000000000" "note=" "ty=Acme Scan 2000 series"
=;wlan0;IPv6;Acme\032Scan\0322000\032\091ABC123\093;_uscan._tcp;local;ACME000000000000.local;192.0.2.10;8080;"duplex=F" "is=platen" "rs=eSCL" "UUID=00000000-0000-4000-8000-000000000000" "ty=Acme Scan 2000 series"
=;wlan0;IPv4;Acme\032Scan\0322000\032\091ABC123\093;_uscan._tcp;local;ACME000000000000.local;192.0.2.10;8080;"duplex=F" "is=platen" "rs=eSCL" "UUID=00000000-0000-4000-8000-000000000000" "ty=Acme Scan 2000 series"
=;eth0;IPv4;Other\032One;_uscan._tcp;local;other.local;192.0.2.20;80;"rs=/escl/" "note=a \"quoted\" note"
=;eth0;IPv4;Root\032Only;_uscan._tcp;local;root.local;192.0.2.30;8080;"rs="
=;eth0;IPv6;Six;_uscan._tcp;local;six.local;2001:db8::5;8080;"ty=Six Scanner""#;

#[test]
fn parses_avahi() {
    let lines: Vec<String> = AVAHI.lines().map(str::to_owned).collect();
    let scanners = parse_avahi(&lines);
    assert_eq!(
        scanners,
        [
            Scanner {
                name: "Acme Scan 2000 [ABC123]".into(),
                url: "http://192.0.2.10:8080/eSCL".into(),
                model: "Acme Scan 2000 series".into(),
            },
            Scanner {
                name: "Other One".into(),
                url: "http://192.0.2.20:80/escl".into(),
                model: "Other One".into()
            },
            Scanner {
                name: "Root Only".into(),
                url: "http://192.0.2.30:8080".into(),
                model: "Root Only".into()
            },
            Scanner {
                name: "Six".into(),
                url: "http://[2001:db8::5]:8080/eSCL".into(),
                model: "Six Scanner".into()
            },
        ]
    );
    // Only a link-local address: the mDNS host name stands in.
    let only_v6 = parse_avahi(&lines[2..3]);
    assert_eq!(only_v6[0].url, "http://ACME000000000000.local:8080/eSCL");
}

#[test]
fn unescapes_labels() {
    assert_eq!(unescape_dns(r"A\032B\.C\\D\195\169"), "A B.C\\Dé");
}
