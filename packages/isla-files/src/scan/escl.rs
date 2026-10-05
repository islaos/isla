//! eSCL (AirScan): finding scanners with avahi-browse, reading their
//! capabilities and status, and running one scan job.

use std::collections::HashMap;
use std::io::{BufRead, BufReader};
use std::net::IpAddr;
use std::process::{Command, Stdio};
use std::sync::LazyLock;
use std::sync::mpsc;
use std::time::{Duration, Instant};

use anyhow::{Context, Result, anyhow, bail};
use quick_xml::Reader;
use quick_xml::events::Event;

#[derive(Clone, Debug, PartialEq)]
pub struct Scanner {
    pub name: String,
    pub url: String,
    pub model: String,
}

/// One resolved avahi-browse line and where it came from.
struct Found {
    scanner: Scanner,
    key: String,
    ipv4: bool,
}

/// Parses `avahi-browse -p` output: resolved (`=`) lines become scanners,
/// one per device (TXT `UUID`, else the service name), preferring an IPv4
/// address since the same device shows up once per interface and family.
pub fn parse_avahi(lines: &[String]) -> Vec<Scanner> {
    let mut found: Vec<Found> = Vec::new();
    for line in lines {
        let Some(item) = parse_avahi_line(line) else { continue };
        match found.iter_mut().find(|f| f.key == item.key) {
            Some(existing) if !existing.ipv4 && item.ipv4 => *existing = item,
            Some(_) => {}
            None => found.push(item),
        }
    }
    found.into_iter().map(|f| f.scanner).collect()
}

fn parse_avahi_line(line: &str) -> Option<Found> {
    // =;iface;protocol;name;type;domain;host;address;port;txt
    let fields: Vec<&str> = line.splitn(10, ';').collect();
    if fields.len() < 9 || fields[0] != "=" {
        return None;
    }
    let name = unescape_dns(fields[3]);
    let host = unescape_dns(fields[6]);
    let address = fields[7];
    let port: u16 = fields[8].parse().ok()?;
    let txt = fields.get(9).map(|t| parse_txt(t)).unwrap_or_default();
    let ip: Option<IpAddr> = address.parse().ok();
    let authority = match ip {
        Some(IpAddr::V4(v4)) => v4.to_string(),
        // A link-local address needs a zone the URL cannot carry; the
        // host name resolves through mDNS instead.
        Some(IpAddr::V6(v6)) if (v6.segments()[0] & 0xffc0) == 0xfe80 => {
            host.trim_end_matches('.').to_owned()
        }
        Some(IpAddr::V6(v6)) => format!("[{v6}]"),
        None => host.trim_end_matches('.').to_owned(),
    };
    let root = txt.get("rs").map(|s| s.trim_matches('/')).unwrap_or("eSCL");
    let url = if root.is_empty() {
        format!("http://{authority}:{port}")
    } else {
        format!("http://{authority}:{port}/{root}")
    };
    let key = txt.get("uuid").map(|u| u.to_ascii_lowercase()).unwrap_or_else(|| name.clone());
    let model = txt.get("ty").cloned().unwrap_or_else(|| name.clone());
    Some(Found { scanner: Scanner { name, url, model }, key, ipv4: matches!(ip, Some(IpAddr::V4(_))) })
}

/// DNS-SD labels as avahi prints them: `\032` is a decimal byte, `\.` a
/// literal character.
fn unescape_dns(text: &str) -> String {
    let bytes = text.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut i = 0;
    while i < bytes.len() {
        if bytes[i] == b'\\' && i + 1 < bytes.len() {
            let digits = bytes.get(i + 1..i + 4).filter(|d| d.iter().all(u8::is_ascii_digit));
            if let Some(n) = digits.and_then(|d| std::str::from_utf8(d).ok()?.parse::<u8>().ok()) {
                out.push(n);
                i += 4;
            } else {
                out.push(bytes[i + 1]);
                i += 2;
            }
        } else {
            out.push(bytes[i]);
            i += 1;
        }
    }
    String::from_utf8_lossy(&out).into_owned()
}

/// `"k=v" "k2=v 2"` into a map with lowercase keys.
fn parse_txt(text: &str) -> HashMap<String, String> {
    let mut map = HashMap::new();
    let mut chars = text.chars();
    while let Some(c) = chars.next() {
        if c != '"' {
            continue;
        }
        let mut item = String::new();
        while let Some(c) = chars.next() {
            match c {
                '"' => break,
                '\\' => item.extend(chars.next()),
                c => item.push(c),
            }
        }
        if let Some((k, v)) = item.split_once('=') {
            map.insert(k.to_ascii_lowercase(), v.to_owned());
        }
    }
    map
}

/// Browses `_uscan._tcp` and returns the scanners found. avahi-browse runs
/// without `-t`: a sleeping device can take several seconds to answer the
/// resolve, and `-t` gives up on it. It stops once every service seen is
/// resolved, when nothing shows up at all, or at a deadline.
pub fn discover() -> Result<Vec<Scanner>> {
    let bin = ["avahi-browse", "/run/current-system/sw/bin/avahi-browse"]
        .into_iter()
        .find(|b| b.starts_with('/') || super::on_path(b))
        .ok_or_else(|| anyhow!("avahi-browse is not installed"))?;
    let mut child = Command::new(bin)
        .args(["-rp", "_uscan._tcp"])
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .spawn()
        .context("running avahi-browse")?;
    let stdout = child.stdout.take().context("avahi-browse stdout")?;
    let (tx, rx) = mpsc::channel();
    std::thread::spawn(move || {
        for line in BufReader::new(stdout).lines().map_while(Result::ok) {
            if tx.send(line).is_err() {
                break;
            }
        }
    });
    let started = Instant::now();
    let mut lines = Vec::new();
    let mut browsed = std::collections::HashSet::new();
    let mut resolved = std::collections::HashSet::new();
    let mut last = Instant::now();
    loop {
        let elapsed = started.elapsed();
        let settled = !browsed.is_empty()
            && browsed.is_subset(&resolved)
            && last.elapsed() > Duration::from_millis(400);
        if elapsed > Duration::from_secs(12)
            || settled
            || (browsed.is_empty() && elapsed > Duration::from_secs(3))
        {
            break;
        }
        match rx.recv_timeout(Duration::from_millis(100)) {
            Ok(line) => {
                last = Instant::now();
                let fields: Vec<&str> = line.splitn(5, ';').collect();
                if fields.len() >= 4 {
                    match fields[0] {
                        "+" => drop(browsed.insert(fields[3].to_owned())),
                        "=" => drop(resolved.insert(fields[3].to_owned())),
                        _ => {}
                    }
                }
                lines.push(line);
            }
            Err(mpsc::RecvTimeoutError::Timeout) => {}
            Err(mpsc::RecvTimeoutError::Disconnected) => break,
        }
    }
    let _ = child.kill();
    let _ = child.wait();
    Ok(parse_avahi(&lines))
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Caps {
    pub version: String,
    pub model: String,
    pub sources: Vec<String>,
    pub colors: Vec<String>,
    pub resolutions: Vec<u32>,
    pub formats: Vec<String>,
    pub max_width: u32,
    pub max_height: u32,
}

fn push_unique<T: PartialEq>(list: &mut Vec<T>, value: T) {
    if !list.contains(&value) {
        list.push(value);
    }
}

/// Parses ScannerCapabilities by local names, so whatever prefixes the
/// device binds its namespaces to do not matter.
pub fn parse_caps(xml: &str) -> Result<Caps> {
    let mut caps = Caps::default();
    let mut reader = Reader::from_str(xml);
    reader.config_mut().trim_text(true);
    let mut path: Vec<String> = Vec::new();
    let (mut format_ext, mut format_plain) = (Vec::new(), Vec::new());
    let (mut platen_size, mut adf_size) = ((0, 0), (0, 0));
    loop {
        match reader.read_event().context("reading scanner capabilities")? {
            Event::Start(e) => {
                let name = String::from_utf8_lossy(e.local_name().as_ref()).into_owned();
                match name.as_str() {
                    "Platen" => push_unique(&mut caps.sources, "platen".to_owned()),
                    "Adf" => push_unique(&mut caps.sources, "adf".to_owned()),
                    _ => {}
                }
                path.push(name);
            }
            Event::End(_) => {
                path.pop();
            }
            Event::Text(t) => {
                let text = t.unescape().context("reading scanner capabilities")?.trim().to_owned();
                let Some(leaf) = path.last() else { continue };
                let under = |n: &str| path.iter().any(|p| p == n);
                match leaf.as_str() {
                    "Version" if path.len() == 2 => caps.version = text,
                    "MakeAndModel" if path.len() == 2 => caps.model = text,
                    "ColorMode" => {
                        let color = match text.as_str() {
                            "RGB24" | "RGB48" => "color",
                            "Grayscale8" | "Grayscale16" => "gray",
                            "BlackAndWhite1" => "bw",
                            _ => continue,
                        };
                        push_unique(&mut caps.colors, color.to_owned());
                    }
                    "XResolution" if under("DiscreteResolution") => {
                        if let Ok(n) = text.parse() {
                            push_unique(&mut caps.resolutions, n);
                        }
                    }
                    "DocumentFormatExt" => push_unique(&mut format_ext, text),
                    "DocumentFormat" => push_unique(&mut format_plain, text),
                    "MaxWidth" | "MaxHeight" => {
                        let n: u32 = text.parse().unwrap_or(0);
                        let size = if under("Platen") { &mut platen_size } else { &mut adf_size };
                        if leaf == "MaxWidth" {
                            size.0 = size.0.max(n);
                        } else {
                            size.1 = size.1.max(n);
                        }
                    }
                    _ => {}
                }
            }
            Event::Eof => break,
            _ => {}
        }
    }
    caps.resolutions.sort_unstable();
    // Order colors the way a picker lists them.
    caps.colors.sort_by_key(|c| ["color", "gray", "bw"].iter().position(|x| x == c));
    let formats = if format_ext.is_empty() { format_plain } else { format_ext };
    caps.formats = formats.into_iter().filter(|f| f != "application/octet-stream").collect();
    (caps.max_width, caps.max_height) = if platen_size.0 > 0 { platen_size } else { adf_size };
    if caps.sources.is_empty() {
        bail!("not an eSCL ScannerCapabilities document");
    }
    Ok(caps)
}

/// The text of the first element named `local` (any prefix), or "".
pub fn first_text(xml: &str, local: &str) -> String {
    let mut reader = Reader::from_str(xml);
    reader.config_mut().trim_text(true);
    let mut inside = false;
    loop {
        match reader.read_event() {
            Ok(Event::Start(e)) => inside = e.local_name().as_ref() == local.as_bytes(),
            Ok(Event::Text(t)) if inside => {
                return t.unescape().map(|s| s.trim().to_owned()).unwrap_or_default();
            }
            Ok(Event::End(_)) => inside = false,
            Ok(Event::Eof) | Err(_) => return String::new(),
            _ => {}
        }
    }
}

/// What one scan asks for.
pub struct Settings<'a> {
    pub version: &'a str,
    pub preview: bool,
    pub photo: bool,
    /// `color`, `gray` or `bw`.
    pub color: &'a str,
    pub resolution: u32,
    /// Full platen, in 300ths of an inch.
    pub width: u32,
    pub height: u32,
}

/// ScanSettings for a JPEG page from the platen.
pub fn settings_xml(s: &Settings) -> String {
    let intent = if s.preview {
        "Preview"
    } else if s.photo {
        "Photo"
    } else {
        "Document"
    };
    let mode = match s.color {
        "gray" => "Grayscale8",
        "bw" => "BlackAndWhite1",
        _ => "RGB24",
    };
    let version = if s.version.is_empty() { "2.63" } else { s.version };
    format!(
        r#"<?xml version="1.0" encoding="UTF-8"?>
<scan:ScanSettings xmlns:scan="http://schemas.hp.com/imaging/escl/2011/05/03" xmlns:pwg="http://www.pwg.org/schemas/2010/12/sm">
  <pwg:Version>{version}</pwg:Version>
  <scan:Intent>{intent}</scan:Intent>
  <pwg:ScanRegions>
    <pwg:ScanRegion>
      <pwg:ContentRegionUnits>escl:ThreeHundredthsOfInches</pwg:ContentRegionUnits>
      <pwg:XOffset>0</pwg:XOffset>
      <pwg:YOffset>0</pwg:YOffset>
      <pwg:Width>{width}</pwg:Width>
      <pwg:Height>{height}</pwg:Height>
    </pwg:ScanRegion>
  </pwg:ScanRegions>
  <pwg:DocumentFormat>image/jpeg</pwg:DocumentFormat>
  <scan:DocumentFormatExt>image/jpeg</scan:DocumentFormatExt>
  <pwg:InputSource>Platen</pwg:InputSource>
  <scan:XResolution>{res}</scan:XResolution>
  <scan:YResolution>{res}</scan:YResolution>
  <scan:ColorMode>{mode}</scan:ColorMode>
</scan:ScanSettings>
"#,
        width = s.width,
        height = s.height,
        res = s.resolution,
    )
}

// HTTP.

static AGENT: LazyLock<ureq::Agent> = LazyLock::new(|| {
    ureq::Agent::config_builder()
        // Status codes are protocol here (201, 503, 404), not errors.
        .http_status_as_error(false)
        .timeout_connect(Some(Duration::from_secs(5)))
        // A 1200 dpi page takes minutes before the first byte.
        .timeout_global(Some(Duration::from_secs(600)))
        .build()
        .into()
});

fn agent() -> &'static ureq::Agent {
    &AGENT
}

const MAX_PAGE: u64 = 512 << 20;

fn get(url: &str) -> Result<(u16, Vec<u8>)> {
    let mut response = agent().get(url).call().with_context(|| format!("contacting the scanner at {url}"))?;
    let status = response.status().as_u16();
    let body = response.body_mut().with_config().limit(MAX_PAGE).read_to_vec()?;
    Ok((status, body))
}

fn get_ok(url: &str) -> Result<String> {
    let (status, body) = get(url)?;
    if status != 200 {
        bail!("scanner answered HTTP {status} for {url}");
    }
    Ok(String::from_utf8_lossy(&body).into_owned())
}

pub fn caps(url: &str) -> Result<Caps> {
    parse_caps(&get_ok(&format!("{url}/ScannerCapabilities"))?)
}

/// `(state, adf state)` from ScannerStatus.
pub fn status(url: &str) -> Result<(String, String)> {
    let xml = get_ok(&format!("{url}/ScannerStatus"))?;
    Ok((first_text(&xml, "State"), first_text(&xml, "AdfState")))
}

/// Where a job lives, from the Location header (absolute, rooted or
/// relative to the eSCL root).
fn job_url(root: &str, location: &str) -> String {
    let location = location.trim().trim_end_matches('/');
    if location.starts_with("http://") || location.starts_with("https://") {
        location.to_owned()
    } else if location.starts_with('/') {
        // Scheme and authority of the root.
        let authority_end = root.find("://").map(|i| i + 3).and_then(|s| root[s..].find('/').map(|e| s + e));
        format!("{}{location}", &root[..authority_end.unwrap_or(root.len())])
    } else {
        format!("{root}/{location}")
    }
}

/// Runs one platen scan and returns the page as JPEG bytes. The job is
/// created over hand-written HTTP: HP's server rejects ureq's lowercase
/// `content-length`/`content-type` with a 400 (GETs carry neither).
pub fn scan(url: &str, settings: &Settings) -> Result<Vec<u8>> {
    let xml = settings_xml(settings);
    let response = crate::print::http::post(
        &format!("{url}/ScanJobs"),
        "text/xml",
        xml.as_bytes(),
        Duration::from_secs(30),
    )
    .with_context(|| format!("contacting the scanner at {url}"))?;
    match response.status {
        201 => {}
        503 => bail!("the scanner is busy"),
        status => bail!("the scanner refused the scan (HTTP {status})"),
    }
    let location =
        response.header("location").ok_or_else(|| anyhow!("the scanner created a job without a location"))?;
    let job = job_url(url, location);
    let result = fetch_page(&job);
    if result.is_err() {
        // Leave the device free for the next try.
        let _ = agent().delete(&job).call();
    }
    result
}

/// One NextDocument: the device answers 503 while it warms up or is still
/// processing, so that is retried for a while. Platen jobs hold one page;
/// asking again would only get a 404.
fn fetch_page(job: &str) -> Result<Vec<u8>> {
    let started = Instant::now();
    loop {
        let (status, body) = get(&format!("{job}/NextDocument"))?;
        match status {
            200 if !body.is_empty() => return Ok(body),
            200 | 503 if started.elapsed() < Duration::from_secs(90) => {
                std::thread::sleep(Duration::from_secs(1))
            }
            503 => bail!("the scanner stayed busy"),
            404 => bail!("the scanner returned no page"),
            _ => bail!("the scanner failed (HTTP {status})"),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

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

    const CAPS: &str = r#"<?xml version="1.0" encoding="UTF-8"?>
<scan:ScannerCapabilities xmlns:scan="http://schemas.hp.com/imaging/escl/2011/05/03" xmlns:pwg="http://www.pwg.org/schemas/2010/12/sm">
  <pwg:Version>2.63</pwg:Version>
  <pwg:MakeAndModel>Acme Scan 2000 series</pwg:MakeAndModel>
  <pwg:SerialNumber>SERIAL0000</pwg:SerialNumber>
  <scan:UUID>00000000-0000-4000-8000-000000000000</scan:UUID>
  <scan:Platen>
    <scan:PlatenInputCaps>
      <scan:MinWidth>8</scan:MinWidth>
      <scan:MaxWidth>2550</scan:MaxWidth>
      <scan:MinHeight>8</scan:MinHeight>
      <scan:MaxHeight>3508</scan:MaxHeight>
      <scan:SettingProfiles>
        <scan:SettingProfile>
          <scan:ColorModes>
            <scan:ColorMode>BlackAndWhite1</scan:ColorMode>
            <scan:ColorMode>Grayscale8</scan:ColorMode>
            <scan:ColorMode>RGB24</scan:ColorMode>
          </scan:ColorModes>
          <scan:DocumentFormats>
            <pwg:DocumentFormat>application/octet-stream</pwg:DocumentFormat>
            <pwg:DocumentFormat>image/jpeg</pwg:DocumentFormat>
            <pwg:DocumentFormat>application/pdf</pwg:DocumentFormat>
            <scan:DocumentFormatExt>image/jpeg</scan:DocumentFormatExt>
            <scan:DocumentFormatExt>application/pdf</scan:DocumentFormatExt>
          </scan:DocumentFormats>
          <scan:SupportedResolutions>
            <scan:DiscreteResolutions>
              <scan:DiscreteResolution><scan:XResolution>300</scan:XResolution><scan:YResolution>300</scan:YResolution></scan:DiscreteResolution>
              <scan:DiscreteResolution><scan:XResolution>75</scan:XResolution><scan:YResolution>75</scan:YResolution></scan:DiscreteResolution>
              <scan:DiscreteResolution><scan:XResolution>150</scan:XResolution><scan:YResolution>150</scan:YResolution></scan:DiscreteResolution>
            </scan:DiscreteResolutions>
          </scan:SupportedResolutions>
        </scan:SettingProfile>
      </scan:SettingProfiles>
      <scan:MaxOpticalXResolution>1200</scan:MaxOpticalXResolution>
    </scan:PlatenInputCaps>
  </scan:Platen>
  <scan:Adf>
    <scan:AdfSimplexInputCaps>
      <scan:MaxWidth>2480</scan:MaxWidth>
      <scan:MaxHeight>4200</scan:MaxHeight>
      <scan:SettingProfiles><scan:SettingProfile><scan:ColorModes>
        <scan:ColorMode>Grayscale8</scan:ColorMode>
      </scan:ColorModes></scan:SettingProfile></scan:SettingProfiles>
    </scan:AdfSimplexInputCaps>
  </scan:Adf>
  <scan:BrightnessSupport><scan:Min>0</scan:Min><scan:Max>2000</scan:Max></scan:BrightnessSupport>
</scan:ScannerCapabilities>"#;

    #[test]
    fn parses_caps() {
        let caps = parse_caps(CAPS).unwrap();
        assert_eq!(
            caps,
            Caps {
                version: "2.63".into(),
                model: "Acme Scan 2000 series".into(),
                sources: vec!["platen".into(), "adf".into()],
                colors: vec!["color".into(), "gray".into(), "bw".into()],
                resolutions: vec![75, 150, 300],
                formats: vec!["image/jpeg".into(), "application/pdf".into()],
                max_width: 2550,
                max_height: 3508,
            }
        );
        // Other prefixes, no DocumentFormatExt.
        let other = CAPS.replace("scan:", "e:").replace("DocumentFormatExt", "Ignored");
        let caps = parse_caps(&other).unwrap();
        assert_eq!(caps.formats, ["image/jpeg", "application/pdf"]);
        assert!(parse_caps("<html/>").is_err());
    }

    #[test]
    fn reads_status() {
        let xml = r#"<scan:ScannerStatus xmlns:scan="s" xmlns:pwg="p"><pwg:Version>2.63</pwg:Version>
            <pwg:State>Processing</pwg:State><scan:AdfState>ScannerAdfEmpty</scan:AdfState>
            <scan:Jobs><scan:JobInfo><pwg:JobState>Completed</pwg:JobState></scan:JobInfo></scan:Jobs></scan:ScannerStatus>"#;
        assert_eq!(first_text(xml, "State"), "Processing");
        assert_eq!(first_text(xml, "AdfState"), "ScannerAdfEmpty");
        assert_eq!(first_text(xml, "Missing"), "");
    }

    #[test]
    fn builds_settings() {
        let xml = settings_xml(&Settings {
            version: "",
            preview: true,
            photo: false,
            color: "gray",
            resolution: 75,
            width: 2550,
            height: 3508,
        });
        assert!(xml.contains("<pwg:Version>2.63</pwg:Version>"));
        assert!(xml.contains("<scan:Intent>Preview</scan:Intent>"));
        assert!(xml.contains("<scan:ColorMode>Grayscale8</scan:ColorMode>"));
        assert!(xml.contains("<scan:XResolution>75</scan:XResolution>"));
        assert!(xml.contains("<pwg:Width>2550</pwg:Width>"));
        assert!(xml.contains("<pwg:Height>3508</pwg:Height>"));
        assert!(xml.contains("<pwg:InputSource>Platen</pwg:InputSource>"));
        // It is well formed and reads back.
        assert_eq!(first_text(&xml, "DocumentFormatExt"), "image/jpeg");
        let doc = settings_xml(&Settings {
            version: "2.1",
            preview: false,
            photo: false,
            color: "color",
            resolution: 300,
            width: 1,
            height: 1,
        });
        assert!(
            doc.contains("<scan:Intent>Document</scan:Intent>")
                && doc.contains("RGB24")
                && doc.contains(">2.1<")
        );
    }

    #[test]
    fn job_urls() {
        let root = "http://192.0.2.10:8080/eSCL";
        assert_eq!(
            job_url(root, "http://192.0.2.10:8080/eSCL/ScanJobs/j1"),
            "http://192.0.2.10:8080/eSCL/ScanJobs/j1"
        );
        assert_eq!(job_url(root, "/eSCL/ScanJobs/j1/"), "http://192.0.2.10:8080/eSCL/ScanJobs/j1");
        assert_eq!(job_url(root, "ScanJobs/j1"), "http://192.0.2.10:8080/eSCL/ScanJobs/j1");
        assert_eq!(job_url("http://192.0.2.10:8080", "/ScanJobs/j1"), "http://192.0.2.10:8080/ScanJobs/j1");
    }

    #[test]
    fn unescapes_labels() {
        assert_eq!(unescape_dns(r"A\032B\.C\\D\195\169"), "A B.C\\Dé");
    }
}
