//! A MangoHud 0.8.4 config file's text: the header, every overlay key of
//! the preset (each one written, as MangoHud only reads the most specific
//! file and shows fps, frametime, frame_timing, cpu_stats and gpu_stats
//! unless told not to), the position, the limit and its keys.

use super::settings::Settings;

/// The first line of every file Isla writes; a file starting with it is
/// Isla's to replace or delete.
pub const HEADER: &str = "# Written by Isla (Settings > Games); replaced on every change.";

/// Every key a preset sets, in the order written.
const KEYS: [&str; 18] = [
    "horizontal",
    "hud_compact",
    "fps",
    "frametime",
    "frame_timing",
    "cpu_stats",
    "cpu_temp",
    "cpu_power",
    "cpu_mhz",
    "core_load",
    "gpu_stats",
    "gpu_temp",
    "gpu_core_clock",
    "gpu_mem_clock",
    "gpu_power",
    "vram",
    "ram",
    "throttling_status",
];

/// The keys each preset turns on; the rest of KEYS are written as 0.
fn shown(preset: &str) -> &'static [&'static str] {
    match preset {
        "fps" => &["fps", "frametime"],
        "compact" => &[
            "horizontal",
            "hud_compact",
            "fps",
            "frametime",
            "cpu_stats",
            "cpu_temp",
            "gpu_stats",
            "gpu_temp",
            "ram",
            "vram",
        ],
        _ => &[
            "fps",
            "frametime",
            "frame_timing",
            "cpu_stats",
            "cpu_temp",
            "cpu_power",
            "cpu_mhz",
            "core_load",
            "gpu_stats",
            "gpu_temp",
            "gpu_core_clock",
            "gpu_mem_clock",
            "gpu_power",
            "vram",
            "ram",
            "throttling_status",
        ],
    }
}

/// The file for `settings` with the frame rate limit `limit` (0: none).
/// `fps_limit=L,0` lets Left Shift+F1 toggle the cap off and on.
pub fn body(settings: &Settings, limit: u32) -> String {
    let on = shown(settings.overlay.preset);
    let mut out = String::with_capacity(512);
    out.push_str(HEADER);
    out.push('\n');
    for key in KEYS {
        out.push_str(&format!("{key}={}\n", u8::from(on.contains(&key))));
    }
    out.push_str(&format!("position={}\n", settings.overlay.position));
    if limit > 0 {
        out.push_str(&format!("fps_limit={limit},0\n"));
    } else {
        out.push_str("fps_limit=0\n");
    }
    out.push_str(&format!("fps_limit_method={}\n", settings.method));
    out.push_str("toggle_hud=Shift_R+F12\ntoggle_fps_limit=Shift_L+F1\n");
    if !settings.overlay.shown {
        out.push_str("no_display\n");
    }
    out
}

/// `(file, text)` for every file of `settings`: `MangoHud.conf` with the
/// global limit, then one per exception with its own.
pub fn files(settings: &Settings) -> Vec<(String, String)> {
    let mut out = vec![("MangoHud.conf".to_string(), body(settings, settings.limit))];
    out.extend(settings.exceptions.iter().map(|e| (e.file(), body(settings, e.limit))));
    out
}
