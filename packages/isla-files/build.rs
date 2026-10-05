//! Links libarchive (archives in `fs/jobs/archive.rs`). pkg-config finds
//! it when it is on PKG_CONFIG_PATH; the Nix build's cc wrapper finds it
//! either way.

use std::process::Command;

fn main() {
    println!("cargo:rerun-if-changed=build.rs");
    println!("cargo:rerun-if-env-changed=PKG_CONFIG_PATH");
    let found = Command::new("pkg-config").args(["--libs-only-L", "libarchive"]).output();
    if let Ok(out) = found
        && out.status.success()
    {
        for flag in String::from_utf8_lossy(&out.stdout).split_whitespace() {
            if let Some(dir) = flag.strip_prefix("-L") {
                println!("cargo:rustc-link-search=native={dir}");
            }
        }
    }
    println!("cargo:rustc-link-lib=archive");
}
