// How Files words its numbers: sizes in KB, MB, GB and TB, dates relative to the story's today, item counts, durations and the selection summary.

// The stories' today: Thursday 15 October 2026 (the calendar's week).
export const today = { year: 2026, month: 9, day: 15 };
const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

// FileRow.qml sizes: one decimal under 10, none above, base 1000.
export function sizeOf(bytes) {
  if (bytes == null) return '';
  const units = ['bytes', 'KB', 'MB', 'GB', 'TB'];
  let n = bytes;
  let u = 0;
  while (n >= 1000 && u < units.length - 1) {
    n /= 1000;
    u += 1;
  }
  if (u === 0) return `${n} bytes`;
  return `${n < 10 ? n.toFixed(1) : Math.round(n)} ${units[u]}`;
}

// `ago` days before today at `at` ('HH:MM'): "Today 09:12", "Yesterday
// 18:40", "12 Oct" this year, "3 Mar 2025" before it.
export function dateOf({ ago = 0, at = '09:00' } = {}) {
  if (ago === 0) return `Today ${at}`;
  if (ago === 1) return `Yesterday ${at}`;
  const d = new Date(Date.UTC(today.year, today.month, today.day - ago));
  const day = `${d.getUTCDate()} ${months[d.getUTCMonth()]}`;
  return d.getUTCFullYear() === today.year ? day : `${day} ${d.getUTCFullYear()}`;
}

// The long form for the info sheet: "Thursday 15 October 2026, 09:12".
export function longDateOf({ ago = 0, at = '09:00' } = {}) {
  const d = new Date(Date.UTC(today.year, today.month, today.day - ago));
  const days = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
  const full = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return `${days[d.getUTCDay()]} ${d.getUTCDate()} ${full[d.getUTCMonth()]} ${d.getUTCFullYear()}, ${at}`;
}

export const countOf = (n, one = 'item', many = `${one}s`) => `${n} ${n === 1 ? one : many}`;

// 83 -> "1:23".
export function clockOf(seconds) {
  const s = Math.max(0, Math.floor(seconds));
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
}

// The status line's summary: "14 items", "3 selected, 12.4 MB".
export function summaryOf(items, selected) {
  if (!selected.length) return countOf(items.length);
  const picked = items.filter((i) => selected.includes(i.id));
  const bytes = picked.reduce((sum, i) => sum + (i.size ?? 0), 0);
  const folders = picked.some((i) => i.kind === 'folder');
  return `${selected.length} selected${bytes && !folders ? `, ${sizeOf(bytes)}` : ''}`;
}

// The stem a rename preselects: everything before the last dot.
export const stemOf = (name) => (name.lastIndexOf('.') > 0 ? name.slice(0, name.lastIndexOf('.')) : name);
