// Synced lyrics for the fictional "Sal na Pele" (written for these stories), with an instrumental break, plus the line that leads at any position.

// {at: seconds into the track, text}; an empty text is an instrumental
// break, drawn as three dots that fill.
export const lyrics = {
  sal: [
    { at: 0, text: '' },
    { at: 11.5, text: 'O vento trouxe o teu nome' },
    { at: 15.8, text: 'Escrito em sal na minha pele' },
    { at: 20.2, text: 'A maré desce devagar' },
    { at: 24.6, text: 'E eu fico aqui a te esperar' },
    { at: 29.0, text: '' },
    { at: 36.4, text: 'Farol aceso no fim da rua' },
    { at: 40.7, text: 'Cada onda volta para mim' },
    { at: 45.1, text: 'Se a noite for comprida' },
    { at: 49.3, text: 'Eu canto até o sol subir' },
    { at: 53.8, text: 'Sal na pele, sal na pele' },
    { at: 58.0, text: 'Teu nome ainda arde em mim' },
  ],
};

// The index of the line at `position` (seconds), -1 before the first.
export function lineAt(lines, position) {
  let index = -1;
  lines.forEach((line, i) => {
    if (line.at <= position) index = i;
  });
  return index;
}

// How far through the current line `position` is, 0 to 1.
export function lineProgress(lines, index, position) {
  if (index < 0) return 0;
  const end = lines[index + 1]?.at ?? lines[index].at + 4;
  return Math.max(0, Math.min(1, (position - lines[index].at) / (end - lines[index].at)));
}
