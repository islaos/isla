//! MangoHud's rendered text: the exact keys of each preset, the limit's two
//! forms, and the hidden overlay.

use crate::games::render::{HEADER, body};
use crate::games::settings::Settings;

const TAIL: &str = "toggle_hud=Shift_R+F12\ntoggle_fps_limit=Shift_L+F1\n";

fn settings(preset: &str) -> Settings {
    let mut s = Settings::default();
    s.overlay.preset = match preset {
        "fps" => "fps",
        "compact" => "compact",
        _ => "detailed",
    };
    s
}

fn keys(on: &[&str]) -> String {
    let all = [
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
    all.iter().map(|k| format!("{k}={}\n", u8::from(on.contains(k)))).collect()
}

#[test]
fn each_preset_writes_every_key() {
    let fps = keys(&["fps", "frametime"]);
    let compact = keys(&[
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
    ]);
    let detailed = keys(&[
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
    ]);
    for (preset, keys) in [("fps", fps), ("compact", compact), ("detailed", detailed)] {
        let expected =
            format!("{HEADER}\n{keys}position=top-left\nfps_limit=60,0\nfps_limit_method=early\n{TAIL}");
        assert_eq!(body(&settings(preset), 60), expected, "{preset}");
    }
    // The defaults MangoHud shows unasked are all written, on or off.
    let fps_file = body(&settings("fps"), 0);
    for key in ["fps=1", "frametime=1", "frame_timing=0", "cpu_stats=0", "gpu_stats=0"] {
        assert!(fps_file.contains(&format!("\n{key}\n")), "{key}");
    }
}

#[test]
fn limit_method_position_and_hidden_overlay() {
    let mut s = settings("fps");
    s.method = "late";
    s.overlay.position = "bottom-right";
    s.overlay.shown = false;
    let text = body(&s, 0);
    let end = format!("position=bottom-right\nfps_limit=0\nfps_limit_method=late\n{TAIL}no_display\n");
    assert!(text.ends_with(&end), "{text}");
    assert!(body(&s, 144).contains("\nfps_limit=144,0\n"));
}
