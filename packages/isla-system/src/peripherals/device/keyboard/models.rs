//! The names of the keyboards a Keychron Link receiver knows only by their
//! product id (Keychron/qmk_firmware, `keyboards/keychron`).

/// By product id without its last digit, which is the layout (ANSI, ISO, JIS).
const MODELS: [(u16, &str); 44] = [
    (0x080, "Q0 Max"),
    (0x081, "Q1 Max"),
    (0x082, "Q2 Max"),
    (0x083, "Q3 Max"),
    (0x085, "Q5 Max"),
    (0x086, "Q6 Max"),
    (0x088, "Q8 Max"),
    (0x08a, "Q10 Max"),
    (0x08b, "Q65 Max"),
    (0x08d, "Q13 Max"),
    (0x08e, "Q14 Max"),
    (0x08f, "Q15 Max"),
    (0x091, "V1 Max"),
    (0x092, "V2 Max"),
    (0x093, "V3 Max"),
    (0x094, "V4 Max"),
    (0x095, "V5 Max"),
    (0x096, "V6 Max"),
    (0x098, "V8 Max"),
    (0x09a, "V10 Max"),
    (0x0a0, "K17 Max"),
    (0x0a1, "K1 Max"),
    (0x0a2, "K2 Max"),
    (0x0a3, "K3 Max"),
    (0x0a4, "K4 Max"),
    (0x0a5, "K5 Max"),
    (0x0a7, "K7 Max"),
    (0x0a8, "K8 Max"),
    (0x0a9, "K9 Max"),
    (0x0aa, "K10 Max"),
    (0x0ab, "K11 Max"),
    (0x0ad, "K13 Max"),
    (0x0af, "K15 Max"),
    (0x0b0, "Q0 HE"),
    (0x0b1, "Q1 HE"),
    (0x0b2, "Q2 HE"),
    (0x0b3, "Q3 HE"),
    (0x0b4, "Q4 HE"),
    (0x0b5, "Q5 HE"),
    (0x0b6, "Q6 HE"),
    (0x0bc, "Q12 HE"),
    (0x0e2, "K2 HE"),
    (0x0e4, "K4 HE"),
    (0x0e6, "K6 HE"),
];

pub fn name(product: u16) -> String {
    let model = match product {
        0x0a06 => "K0 Max",
        0x08c0 => "Q60 Max",
        0x08c3 | 0x08c4 => "Q12 Max",
        0x0e80..=0x0e8f => "K8 HE",
        0x0ea0..=0x0eaf => "K10 HE",
        _ => MODELS.iter().find(|(of, _)| *of == product >> 4).map_or("keyboard", |(_, name)| name),
    };
    format!("Keychron {model}")
}
