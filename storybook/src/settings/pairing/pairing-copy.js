// The words of each Bluetooth pairing request kind, from pairing.js, with what the card shows: a code to compare, a field to type into, or nothing.

// `show`: 'code' (compare), 'entry' (type what the device shows, `digits`
// long) or 'none'. `display` kinds only offer Cancel.
export const pairingKinds = {
  confirm: {
    title: (n) => `Pair with ${n}?`,
    body: () => 'Check that it shows the same code. If you did not start this, decline.',
    show: 'code',
  },
  authorize: { title: (n) => `Pair with ${n}?`, body: () => 'It asks to pair without a code.', show: 'none' },
  service: {
    title: (n) => `Allow ${n} to connect?`,
    body: () => 'It asks to use a service on this computer.',
    show: 'none',
  },
  pinCode: { title: (n) => `Pair with ${n}`, body: (n) => `Type the PIN ${n} shows.`, show: 'entry', digits: 16 },
  passkey: {
    title: (n) => `Pair with ${n}`,
    body: (n) => `Type the 6 digit code ${n} shows.`,
    show: 'entry',
    digits: 6,
  },
  displayPasskey: {
    title: (n) => `Pair with ${n}`,
    body: (n) => `Type this code on ${n}, then press Enter on it.`,
    show: 'code',
    display: true,
  },
};

// PairingCard.qml: 420 wide, padding 24 20 20, sections 16 apart; the
// buttons ignore keys for 600 ms after it opens; it gives up by itself
// after 30 s.
export const pairingSpec = {
  width: 420,
  radius: 34,
  padTop: 24,
  padX: 20,
  gap: 16,
  armTime: 0.6,
  timeout: 30,
  head: 44,
  code: 48,
  field: 40,
  buttons: 36,
};

export function pairingHeight(kind) {
  const k = pairingKinds[kind] ?? pairingKinds.confirm;
  const s = pairingSpec;
  const middle = k.show === 'code' ? s.code + s.gap : k.show === 'entry' ? s.field + s.gap : 0;
  return s.padTop + s.head + s.gap + middle + s.buttons + s.gap + 20 + 20;
}

// "482913" reads "482 913".
export const groupedCode = (code) => `${code.slice(0, 3)} ${code.slice(3)}`;
