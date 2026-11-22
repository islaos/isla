//! A Wine process's exe name as MangoHud 0.8.4 derives it
//! (`get_wine_exe_name`, file_utils.cpp), and the Wine and Steam helper
//! processes that are never the game.

/// Never the game: Wine's and Proton's own processes, crash handlers, and
/// MangoHud's blacklist (blacklist.cpp), compared without case.
const HELPERS: [&str; 55] = [
    "steam.exe",
    "explorer.exe",
    "services.exe",
    "winedevice.exe",
    "plugplay.exe",
    "svchost.exe",
    "rpcss.exe",
    "tabtip.exe",
    "xalia.exe",
    "conhost.exe",
    "wineboot.exe",
    "start.exe",
    "crashreportclient.exe",
    "amazon games ui.exe",
    "battle.net.exe",
    "bethesdanetlauncher.exe",
    "cypresslauncher.exe",
    "eadesktop.exe",
    "ealauncher.exe",
    "epicgameslauncher.exe",
    "epicwebhelper.exe",
    "ffxivlauncher.exe",
    "ffxivlauncher64.exe",
    "galaxyclient.exe",
    "gamescope",
    "gardengate_launcher.exe",
    "gldriverquery",
    "halloy",
    "igoproxy.exe",
    "igoproxy64.exe",
    "iexplore.exe",
    "insurgencyeac.exe",
    "kanvaslauncher.exe",
    "launcher",
    "leagueclient.exe",
    "leagueclientuxrender.exe",
    "marnelauncher.exe",
    "marvelrivals_launcher.exe",
    "monado-service",
    "origin.exe",
    "originthinsetupinternal.exe",
    "plutonium.exe",
    "plutonium-launcher-win32.exe",
    "redlauncher.exe",
    "redprelauncher.exe",
    "rsi launcher.exe",
    "rundll32.exe",
    "socialclubhelper.exe",
    "starcitizen_launcher.exe",
    "steam",
    "steamwebhelper",
    "steamwebhelper.exe",
    "uplaywebcore.exe",
    "vrcompositor",
    "vulkandriverquery",
];

/// Prefixes of the same, compared without case.
const HELPER_PREFIXES: [&str; 2] = ["crashpad", "unitycrashhandler"];

/// A process name (with its `.exe`) that is never the game.
pub fn helper(name: &str) -> bool {
    let name = name.to_lowercase();
    HELPERS.contains(&name.as_str()) || HELPER_PREFIXES.iter().any(|prefix| name.starts_with(prefix))
}

fn ends_exe(text: &str) -> bool {
    text.len() >= 4
        && text.is_char_boundary(text.len() - 4)
        && text[text.len() - 4..].eq_ignore_ascii_case(".exe")
}

/// `text` up to its last `.` (all of it with `keep_ext`, or without one).
fn cut_ext(text: &str, keep_ext: bool) -> &str {
    match text.rfind('.') {
        Some(dot) if !keep_ext => &text[..dot],
        _ => text,
    }
}

/// The name from `comm` (ending in `.exe`; the kernel keeps 15 bytes, so
/// a long name never does) or else from the first `cmdline` argument with
/// a `/` or `\` before its last character, or ending in `.exe`. None when
/// neither gives one. Only meaningful for a Wine process.
pub fn exe_name(comm: &str, cmdline: &[u8], keep_ext: bool) -> Option<String> {
    let comm = comm.trim_end_matches('\n');
    if ends_exe(comm) {
        return Some(cut_ext(comm, keep_ext).to_string());
    }
    for arg in cmdline.split(|&b| b == 0) {
        let arg = String::from_utf8_lossy(arg);
        if arg.is_empty() {
            continue;
        }
        match arg.rfind(['/', '\\']) {
            Some(slash) if slash < arg.len() - 1 => {
                let base = &arg[slash + 1..];
                return Some(cut_ext(base, keep_ext).to_string());
            }
            _ if ends_exe(&arg) => return Some(cut_ext(&arg, keep_ext).to_string()),
            _ => {}
        }
    }
    None
}
