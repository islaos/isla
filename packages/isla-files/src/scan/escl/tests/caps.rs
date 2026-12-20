//! Tests for the capabilities and status documents.

use super::super::caps::{Caps, first_text, parse_caps};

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
