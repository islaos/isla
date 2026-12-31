//! A headset's own features, every control among them.

/// The headset's features by index, each with its version.
const FEATURES: [(u16, u8); 9] = [
    (0, 0),
    (0x0104, 3),
    (0x0108, 2),
    (0x0601, 2),
    (0x0602, 1),
    (0x0604, 2),
    (0x0618, 1),
    (0x020d, 2),
    (0x0100, 6),
];
const FREQUENCIES: [u16; 10] = [20, 50, 125, 250, 500, 1000, 2500, 5000, 10000, 20000];

pub struct Headset {
    pub asleep: bool,
    pub mute: u8,
    pub snr: u8,
    pub eco: u8,
    pub sidetone: u8,
    pub sleep: u8,
    /// Raw gains; 120 is 0 dB.
    pub gains: [u16; 10],
}

impl Default for Headset {
    fn default() -> Headset {
        let gains = [120; 10];
        Headset { asleep: false, mute: 0, snr: 0, eco: 0, sidetone: 0, sleep: 30, gains }
    }
}

impl Headset {
    fn bands(&self) -> Vec<u8> {
        let mut out = vec![0];
        for (frequency, gain) in FREQUENCIES.iter().zip(self.gains) {
            out.extend(frequency.to_be_bytes());
            out.push(0x16);
            out.extend(gain.to_be_bytes());
        }
        out
    }

    pub(super) fn run(&mut self, index: u8, function: u8, p: &[u8]) -> Vec<u8> {
        let feature = FEATURES.get(usize::from(index)).map_or(0, |f| f.0);
        match (feature, function) {
            (0, 0) => {
                let id = u16::from_be_bytes([p[0], p[1]]);
                let at = FEATURES.iter().position(|f| f.0 == id).unwrap_or(0);
                vec![at as u8, 0, FEATURES[at].1]
            }
            (0x0104, 0) => vec![36, 40, 0],
            (0x0108, 0) => vec![self.sleep],
            (0x0601, 0) => vec![self.mute],
            (0x0602, 0) => vec![self.snr],
            (0x0604, 0) => vec![1, 0, 0, self.sidetone],
            (0x0604, 2) => vec![0xe8, 9, 10],
            (0x0618, 0) => vec![self.eco, 0x3d],
            (0x020d, 0) => vec![1, 1, 0xfa, 6, 0, 0xf1, 0, 0, 0, 0x16, 0x0a],
            (0x020d, 3) => vec![0],
            (0x020d, 1) => self.bands(),
            _ => {
                self.write(feature, p);
                Vec::new()
            }
        }
    }

    fn write(&mut self, feature: u16, p: &[u8]) {
        match feature {
            0x0108 => self.sleep = p[0],
            0x0601 => self.mute = p[0],
            0x0602 => self.snr = p[0],
            0x0604 => self.sidetone = p[2],
            0x0618 => self.eco = p[0],
            0x020d => {
                for (gain, band) in self.gains.iter_mut().zip(p[3..].as_chunks::<5>().0) {
                    *gain = u16::from_be_bytes([band[3], band[4]]);
                }
            }
            _ => {}
        }
    }
}
