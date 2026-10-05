//! Exec field handling: splitting the desktop-entry `Exec` value into
//! arguments and expanding its `%f %F %u %U` field codes into commands.

use std::path::{Path, PathBuf};
use std::str::Chars;

use anyhow::{Result, bail};

/// Splits an Exec value into arguments, honoring double quotes and the
/// backslash escapes allowed inside them.
pub fn split_exec(exec: &str) -> Result<Vec<String>> {
    let mut args = Vec::new();
    let mut current = String::new();
    let mut in_arg = false;
    let mut chars = exec.chars();
    while let Some(c) = chars.next() {
        match c {
            '"' => {
                in_arg = true;
                read_quoted(&mut chars, &mut current)?;
            }
            ' ' | '\t' => {
                if in_arg {
                    args.push(std::mem::take(&mut current));
                    in_arg = false;
                }
            }
            other => {
                current.push(other);
                in_arg = true;
            }
        }
    }
    if in_arg {
        args.push(current);
    }
    Ok(args)
}

/// Reads a double-quoted section, after its opening quote, into `current`.
fn read_quoted(chars: &mut Chars, current: &mut String) -> Result<()> {
    loop {
        match chars.next() {
            Some('"') => return Ok(()),
            Some('\\') => match chars.next() {
                Some(e @ ('"' | '`' | '$' | '\\')) => current.push(e),
                Some(other) => {
                    current.push('\\');
                    current.push(other);
                }
                None => bail!("unterminated escape in Exec"),
            },
            Some(other) => current.push(other),
            None => bail!("unterminated quote in Exec"),
        }
    }
}

fn file(p: &Path) -> String {
    p.to_string_lossy().into_owned()
}

fn uri(p: &Path) -> String {
    crate::thumbs::uri_for(p)
}

/// Expands Exec field codes for `paths`: one command per file for `%f` and
/// `%u`, a single command for `%F` and `%U`, none of the files when the
/// entry takes none. `%i %c %k` and deprecated codes are dropped.
pub fn expand_exec(exec: &str, paths: &[PathBuf]) -> Result<Vec<Vec<String>>> {
    let args = split_exec(exec)?;
    let single = args.iter().any(|a| a.contains("%f") || a.contains("%u"));
    let groups: Vec<&[PathBuf]> =
        if single && paths.len() > 1 { paths.chunks(1).collect() } else { vec![paths] };
    let mut commands = Vec::new();
    for group in groups {
        let argv = expand_group(&args, group);
        if !argv.is_empty() {
            commands.push(argv);
        }
    }
    Ok(commands)
}

/// The argv of one command, for the files in `group`.
fn expand_group(args: &[String], group: &[PathBuf]) -> Vec<String> {
    let mut argv = Vec::new();
    for arg in args {
        match arg.as_str() {
            "%F" => argv.extend(group.iter().map(|p| file(p))),
            "%U" => argv.extend(group.iter().map(|p| uri(p))),
            "%f" | "%u" if group.is_empty() => {}
            "%i" | "%c" | "%k" | "%d" | "%D" | "%n" | "%N" | "%v" | "%m" => {}
            _ => argv.push(expand_arg(arg, group)),
        }
    }
    argv
}

/// Expands the field codes embedded in one argument with the first file.
fn expand_arg(arg: &str, group: &[PathBuf]) -> String {
    let first = group.first();
    let mut out = String::new();
    let mut chars = arg.chars();
    while let Some(c) = chars.next() {
        if c != '%' {
            out.push(c);
            continue;
        }
        match chars.next() {
            Some('%') => out.push('%'),
            Some('f') | Some('F') => out.push_str(&first.map(|p| file(p)).unwrap_or_default()),
            Some('u') | Some('U') => out.push_str(&first.map(|p| uri(p)).unwrap_or_default()),
            _ => {}
        }
    }
    out
}
