//! Printer discovery: the queue list with the user's default, and one
//! printer's options for the print sheet (`printers`, `printerOptions`).

use anyhow::{Result, anyhow};
use serde_json::{Value as Json, json};

use super::cups::{call, printer_path, printer_uri, request};
use super::ipp::{self, Attr, Group, Value};
use super::names::{printer_state, quality_name, reasons};

const LIST_ATTRS: &[&str] = &[
    "printer-name",
    "printer-info",
    "printer-make-and-model",
    "printer-state",
    "printer-state-reasons",
    "printer-is-accepting-jobs",
];

const OPTION_ATTRS: &[&str] = &[
    "copies-supported",
    "copies-default",
    "print-color-mode-supported",
    "print-color-mode-default",
    "sides-supported",
    "sides-default",
    "media-supported",
    "media-default",
    "print-quality-supported",
    "print-quality-default",
    "page-ranges-supported",
    "document-format-supported",
    "printer-state",
    "printer-state-reasons",
    "printer-is-accepting-jobs",
    "printer-make-and-model",
    "printer-info",
];

pub(super) fn list() -> Result<Json> {
    let mut msg = request(ipp::CUPS_GET_PRINTERS, None);
    msg.op_attr(Attr::keywords("requested-attributes", LIST_ATTRS));
    let reply = call("/", &msg)?;
    let default = default_printer();
    let printers: Vec<Json> = reply
        .groups(ipp::PRINTER)
        .filter_map(|p| {
            let name = p.str("printer-name")?;
            Some(json!({
                "name": name,
                "info": p.str("printer-info").unwrap_or(name),
                "model": p.str("printer-make-and-model").unwrap_or(""),
                "state": printer_state(p.int("printer-state").unwrap_or(3)),
                "reasons": reasons(p.strs("printer-state-reasons")),
                "default": default.as_deref() == Some(name),
                "accepting": p.first("printer-is-accepting-jobs") != Some(&Value::Boolean(false)),
            }))
        })
        .collect();
    Ok(json!({ "printers": printers }))
}

/// The user's default destination the way `lp` finds it: `$LPDEST`,
/// `$PRINTER`, `~/.cups/lpoptions`, then the server default.
fn default_printer() -> Option<String> {
    for var in ["LPDEST", "PRINTER"] {
        if let Some(name) = std::env::var(var).ok().filter(|v| !v.is_empty()) {
            return Some(name);
        }
    }
    if let Ok(text) = std::fs::read_to_string(crate::entry::home().join(".cups/lpoptions")) {
        let name = text
            .lines()
            .find_map(|l| l.strip_prefix("Default ").and_then(|rest| rest.split_whitespace().next()));
        if let Some(name) = name {
            // `name/instance`: the instance shares the queue.
            return Some(name.split('/').next().unwrap_or(name).to_owned());
        }
    }
    let mut msg = request(ipp::CUPS_GET_DEFAULT, None);
    msg.op_attr(Attr::keywords("requested-attributes", &["printer-name"]));
    // No default is a not-found status, not a failure worth reporting.
    let reply = call("/", &msg).ok()?;
    reply.group(ipp::PRINTER)?.str("printer-name").map(str::to_owned)
}

pub(super) fn options(printer: &str) -> Result<Json> {
    let mut msg = request(ipp::GET_PRINTER_ATTRIBUTES, Some(&printer_uri(printer)));
    msg.op_attr(Attr::keywords("requested-attributes", OPTION_ATTRS));
    let reply = call(&printer_path(printer), &msg)?;
    let p = reply.group(ipp::PRINTER).ok_or_else(|| anyhow!("CUPS sent no attributes for {printer}"))?;
    let copies = match p.first("copies-supported") {
        Some(Value::Range(lo, hi)) => [*lo, *hi],
        _ => [1, 1],
    };
    Ok(json!({
        "copies": copies,
        "colors": p.strs("print-color-mode-supported"),
        "sides": p.strs("sides-supported"),
        // custom_min_/custom_max_ are the bounds of custom sizes, not sizes.
        "media": p
            .strs("media-supported")
            .into_iter()
            .filter(|m| !m.starts_with("custom_min_") && !m.starts_with("custom_max_"))
            .collect::<Vec<_>>(),
        "mediaDefault": p.str("media-default").unwrap_or(""),
        "qualities": qualities(p, "print-quality-supported"),
        "pageRanges": p.first("page-ranges-supported") == Some(&Value::Boolean(true)),
        "formats": p.strs("document-format-supported"),
        // Not in the table but cheap: lets the sheet preselect what CUPS
        // would use anyway.
        "copiesDefault": p.int("copies-default").unwrap_or(1),
        "colorDefault": p.str("print-color-mode-default").unwrap_or(""),
        "sidesDefault": p.str("sides-default").unwrap_or(""),
        "qualityDefault": qualities(p, "print-quality-default").first().copied().unwrap_or(""),
        "state": printer_state(p.int("printer-state").unwrap_or(3)),
        "reasons": reasons(p.strs("printer-state-reasons")),
        "accepting": p.first("printer-is-accepting-jobs") != Some(&Value::Boolean(false)),
        "model": p.str("printer-make-and-model").unwrap_or(""),
        "info": p.str("printer-info").unwrap_or(printer),
    }))
}

/// The print-quality enums of attribute `name`, as quality names.
fn qualities(p: &Group, name: &str) -> Vec<&'static str> {
    p.get(name)
        .map(|a| a.values.iter().filter_map(Value::as_int).filter_map(quality_name).collect())
        .unwrap_or_default()
}
