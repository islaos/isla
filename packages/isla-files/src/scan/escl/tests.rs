//! Tests for the eSCL module: avahi parsing, capabilities, status,
//! ScanSettings and job URLs.

use super::avahi::{Scanner, parse_avahi, unescape_dns};
use super::caps::{Caps, first_text, parse_caps};
use super::job::job_url;
use super::settings::{Settings, settings_xml};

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
        doc.contains("<scan:Intent>Document</scan:Intent>") && doc.contains("RGB24") && doc.contains(">2.1<")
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

#[test]
fn settings_xml_is_exact() {
    let xml = settings_xml(&Settings {
        version: "2.1",
        preview: false,
        photo: true,
        color: "bw",
        resolution: 600,
        width: 2480,
        height: 3508,
    });
    let expected = r#"<?xml version="1.0" encoding="UTF-8"?>
<scan:ScanSettings xmlns:scan="http://schemas.hp.com/imaging/escl/2011/05/03" xmlns:pwg="http://www.pwg.org/schemas/2010/12/sm">
  <pwg:Version>2.1</pwg:Version>
  <scan:Intent>Photo</scan:Intent>
  <pwg:ScanRegions>
    <pwg:ScanRegion>
      <pwg:ContentRegionUnits>escl:ThreeHundredthsOfInches</pwg:ContentRegionUnits>
      <pwg:XOffset>0</pwg:XOffset>
      <pwg:YOffset>0</pwg:YOffset>
      <pwg:Width>2480</pwg:Width>
      <pwg:Height>3508</pwg:Height>
    </pwg:ScanRegion>
  </pwg:ScanRegions>
  <pwg:DocumentFormat>image/jpeg</pwg:DocumentFormat>
  <scan:DocumentFormatExt>image/jpeg</scan:DocumentFormatExt>
  <pwg:InputSource>Platen</pwg:InputSource>
  <scan:XResolution>600</scan:XResolution>
  <scan:YResolution>600</scan:YResolution>
  <scan:ColorMode>BlackAndWhite1</scan:ColorMode>
</scan:ScanSettings>
"#;
    assert_eq!(xml, expected);
}
