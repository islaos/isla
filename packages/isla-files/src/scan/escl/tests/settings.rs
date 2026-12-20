//! Tests for ScanSettings XML and job URLs.

use super::super::caps::first_text;
use super::super::job::job_url;
use super::super::settings::{Settings, settings_xml};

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
