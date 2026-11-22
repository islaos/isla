//! The running games from a fake /proc tree, and the Wine name rule.

use std::os::unix::fs::symlink;
use std::path::Path;

use super::Tree;
use crate::games::library::App;
use crate::games::running::{Game, scan};
use crate::games::watch::fixture;
use crate::games::wine::{exe_name, helper};

/// pid, ppid, comm, cmdline (spaces for NULs), exe link, rss, maps MangoHud.
type Fake = (u32, u32, &'static str, &'static str, &'static str, u64, bool);

/// One fake process: its stat, cmdline, exe link and maps.
fn process(proc: &Path, (pid, ppid, comm, cmdline, exe, rss, mango): Fake) {
    let dir = proc.join(pid.to_string());
    std::fs::create_dir_all(&dir).unwrap();
    let zeros = "0 ".repeat(19);
    std::fs::write(dir.join("stat"), format!("{pid} ({comm}) S {ppid} {zeros}{rss} 0 0\n")).unwrap();
    std::fs::write(dir.join("cmdline"), cmdline.replace(' ', "\0")).unwrap();
    symlink(exe, dir.join("exe")).unwrap();
    let lib =
        if mango { "/nix/store/x-mangohud/lib/mangohud/libMangoHud_opengl.so" } else { "/usr/lib/libc.so.6" };
    let maps = format!("7f00-7f01 r-xp 00000000 00:1f 1 /usr/lib/ld.so\n7f02-7f03 r--p 0 0 2 {lib}\n");
    std::fs::write(dir.join("maps"), maps).unwrap();
}

const PRELOADER: &str = "/home/u/.steam/compatibilitytools.d/proton/files/bin/wine64-preloader";
const REAPER: &str = "/home/u/.local/share/Steam/ubuntu12_32/reaper";
const CITIES: &str = "/srv/lib/steamapps/common/Cities Skylines II";
const NATIVE: &str = "/srv/lib/steamapps/common/Native";

const PROCS: [Fake; 16] = [
    // Cities: Skylines II through Proton, with Wine's own processes.
    (100, 1, "reaper", "reaper SteamLaunch AppId=949230 -- proton waitforexitandrun", REAPER, 10, false),
    (101, 100, "pv-adverb", "pv-adverb --", "/usr/lib/pv-adverb", 50, false),
    (102, 101, "wineserver", "wineserver", "/proton/files/bin/wineserver", 400, false),
    (103, 101, "steam.exe", "C:\\windows\\system32\\steam.exe", PRELOADER, 500, false),
    (104, 103, "Cities2.exe", "Z:\\srv\\Cities2.exe", PRELOADER, 9000, true),
    (105, 101, "explorer.exe", "C:\\windows\\explorer.exe /desktop", PRELOADER, 99999, false),
    (106, 104, "UnityCrashHandl", "Z:\\srv\\UnityCrashHandler64.exe --attach", PRELOADER, 99999, false),
    (107, 101, "winedevice.exe", "C:\\windows\\system32\\winedevice.exe", PRELOADER, 99999, false),
    // A native game, its launcher script and a smaller helper in its folder.
    (200, 1, "reaper", "reaper SteamLaunch AppId=20 -- run.sh", REAPER, 10, false),
    (201, 200, "bash", "bash run.sh", "/usr/bin/bash", 900000, false),
    (202, 201, "game.x86_64", "./game.x86_64", "/srv/lib/steamapps/common/Native/game.x86_64", 800, false),
    (203, 201, "helper", "./helper", "/srv/lib/steamapps/common/Native/bin/helper", 100, false),
    // An app Steam does not know, with a name longer than comm holds.
    (300, 1, "reaper", "reaper SteamLaunch AppId=30 --", REAPER, 10, false),
    (301, 300, "VeryLongGameNam", "Z:\\g\\VeryLongGameName-Win64-Shipping.exe -dx12", PRELOADER, 70, true),
    // A reaper without SteamLaunch is not Steam's.
    (400, 1, "reaper", "reaper AppId=40", REAPER, 10, false),
    (401, 400, "Other.exe", "Z:\\Other.exe", PRELOADER, 70, true),
];

#[test]
fn the_game_below_each_reaper_is_picked() {
    let tree = Tree::new("proc");
    let proc = tree.path("proc");
    for fake in PROCS {
        process(&proc, fake);
    }
    // Not a process: skipped.
    std::fs::create_dir_all(proc.join("self")).unwrap();
    let mut lookup = |appid: &str| match appid {
        "949230" => Some(App { appid: appid.into(), name: "Cities: Skylines II".into(), dir: CITIES.into() }),
        "20" => Some(App { appid: appid.into(), name: "Native".into(), dir: NATIVE.into() }),
        _ => None,
    };
    let found = scan(&proc, &mut lookup);
    let game = |appid: &str, name: &str, exe: &str, wine, pid, mangohud| Game {
        appid: appid.into(),
        name: name.into(),
        exe: exe.into(),
        wine,
        pid,
        mangohud,
    };
    assert_eq!(
        found,
        vec![
            game("949230", "Cities: Skylines II", "Cities2", true, 104, true),
            game("20", "Native", "game.x86_64", false, 202, false),
            game("30", "VeryLongGameName-Win64-Shipping", "VeryLongGameName-Win64-Shipping", true, 301, true),
        ]
    );
    assert!(scan(&tree.path("missing"), &mut |_| None).is_empty());
}

#[test]
fn wine_names_follow_mangohud() {
    // comm ends in .exe: it wins, any case.
    assert_eq!(exe_name("Cities2.exe\n", b"Z:\\x\\Other.exe\0", false).as_deref(), Some("Cities2"));
    assert_eq!(exe_name("GAME.EXE", b"", false).as_deref(), Some("GAME"));
    assert_eq!(exe_name("Cities2.exe", b"", true).as_deref(), Some("Cities2.exe"));
    // A long name: comm is cut at 15 bytes, the cmdline has it whole.
    let cmd = b"Z:\\games\\x.y\\VeryLongGameName-Win64-Shipping.exe\0-dx12\0";
    assert_eq!(exe_name("VeryLongGameNam", cmd, false).as_deref(), Some("VeryLongGameName-Win64-Shipping"));
    assert_eq!(
        exe_name("VeryLongGameNam", cmd, true).as_deref(),
        Some("VeryLongGameName-Win64-Shipping.exe")
    );
    // A dot only in a folder name is not an extension.
    assert_eq!(exe_name("x", b"C:\\a.b\\game\0", false).as_deref(), Some("game"));
    // The first argument with a separator before its last character wins,
    // even without .exe; a trailing separator does not count.
    assert_eq!(exe_name("x", b"C:\\dir\\\0/opt/tool\0", false).as_deref(), Some("tool"));
    assert_eq!(exe_name("x", b"plain\0game.exe\0", false).as_deref(), Some("game"));
    assert_eq!(exe_name("x", b"plain\0args\0", false), None);
    assert!(helper("Steam.exe") && helper("crashpad_handler.exe") && helper("UnityCrashHandler64.exe"));
    assert!(helper("EpicGamesLauncher.exe") && helper("Launcher") && !helper("Cities2.exe"));
}

#[test]
fn the_sandbox_fixture_keeps_only_whole_entries() {
    let tree = Tree::new("fixture");
    let good = r#"{"appid":"1","name":"A","exe":"a","wine":true,"pid":5,"mangohud":false,"extra":1}"#;
    let path = tree.write("running.json", format!(r#"[{good},{{"appid":"2"}},3]"#).as_bytes());
    let games = fixture(&path);
    assert_eq!(games.len(), 1);
    assert_eq!(games[0]["pid"], 5);
    assert!(games[0].get("extra").is_none());
    tree.write("running.json", b"{}");
    assert!(fixture(&path).is_empty());
    assert!(fixture(&tree.path("none.json")).is_empty());
}
