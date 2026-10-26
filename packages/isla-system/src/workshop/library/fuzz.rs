//! A deterministic fuzz pass: thousands of seeded byte mutations of sample
//! vdf and project.json inputs never panic and stay within the caps.

use super::{project, roots, vdf};

/// xorshift64: a fixed seed, the same run every time.
struct Rng(u64);

impl Rng {
    fn next(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0
    }

    fn below(&mut self, n: usize) -> usize {
        (self.next() % n.max(1) as u64) as usize
    }
}

/// Bytes the parsers care about, mixed with random ones.
const SPECIAL: &[u8] = b"{}\"\\/\n\t :,[]0123456789\x00\xff\xe2\x80\xae";

fn mutate(rng: &mut Rng, input: &mut Vec<u8>) {
    for _ in 0..=rng.below(4) {
        let at = rng.below(input.len() + 1);
        let byte = if rng.below(2) == 0 { SPECIAL[rng.below(SPECIAL.len())] } else { rng.next() as u8 };
        match rng.below(5) {
            0 if at < input.len() => input[at] = byte,
            1 => input.insert(at, byte),
            2 if at < input.len() => {
                input.remove(at);
            }
            3 if at < input.len() => {
                let end = (at + 1 + rng.below(32)).min(input.len());
                let copy = input[at..end].to_vec();
                input.splice(at..at, copy);
            }
            _ => input.truncate(at),
        }
    }
}

const VDF: &str = "\"libraryfolders\"\n{\n\t\"0\"\n\t{\n\t\t\"path\"\t\t\"/home/u/.local/share/Steam\"\n\
                   \t\t\"apps\"\n\t\t{\n\t\t\t\"431960\"\t\t\"123\"\n\t\t}\n\t}\n\t// note\n\
                   \t\"1\"\t\"/mnt/old\\\\lib\"\n\tbare { k v }\n}\n";
const PROJECT: &str = r#"{"type":"Video","file":"sub/rain.mp4","title":"Rainy \u202e window",
    "tags":["Nature","Abstract"],"contentrating":"Everyone","general":{"properties":{"a":[1,2,{"b":null}]}}}"#;

#[test]
fn mutated_vdfs_never_panic() {
    let mut rng = Rng(0x9E37_79B9_7F4A_7C15);
    for round in 0..4000 {
        let mut input = VDF.as_bytes().to_vec();
        for _ in 0..=round % 8 {
            mutate(&mut rng, &mut input);
        }
        if let Some(doc) = vdf::parse(&input) {
            assert!(vdf::depth(&doc) <= vdf::MAX_DEPTH);
            if let Some(libraries) = roots::from_doc(&doc, "/root", |_| false) {
                assert!(libraries.iter().all(|l| l.path.starts_with('/') && !l.path.contains("/../")));
            }
        }
    }
}

#[test]
fn mutated_projects_never_panic() {
    let mut rng = Rng(0xD1B5_4A32_D192_ED03);
    for round in 0..4000 {
        let mut input = PROJECT.as_bytes().to_vec();
        for _ in 0..=round % 8 {
            mutate(&mut rng, &mut input);
        }
        if let Some(found) = project::parse(&input) {
            assert!(found.title.chars().count() <= 120);
            assert!(found.tags.len() <= 16 && found.tags.iter().all(|t| t.chars().count() <= 40));
            assert!(!found.title.chars().any(|c| c.is_control() || c == '\u{202E}'));
            if let Some(parts) = found.file.as_deref().and_then(project::parts) {
                assert!(parts.iter().all(|p| !p.is_empty() && *p != ".." && !p.contains('\\')));
            }
        }
    }
}
