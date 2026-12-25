// The manual layout: the disk's partitions as a list to edit, and the edits (delete, create, change).
import { diskById, espSize } from './fixtures.js';
import { freeOf } from './state.js';

export const fsOptions = ['ext4', 'btrfs', 'fat32'];

export const manualOf = (diskId) => diskById(diskId).parts.map((p) => ({ ...p, mount: p.mount ?? '', keep: true }));
export const freeSpace = (diskId, list) => freeOf(diskById(diskId), list);

export function deletePart(st, id) {
  const p = st.manual.find((x) => x.id === id);
  return { manual: st.manual.filter((x) => x.id !== id), wiped: p.fresh ? st.wiped : [...st.wiped, p.name], sel: null };
}

// A new partition takes the free space (an EFI one when there is none yet).
export function createPart(st) {
  const free = freeSpace(st.disk, st.manual);
  const needsEsp = !st.manual.some((p) => p.mount === '/boot');
  const n = st.manual.filter((p) => p.fresh).length + 1;
  const part = needsEsp
    ? { id: `n${n}`, name: 'EFI', fs: 'fat32', size: espSize, mount: '/boot', fresh: true, format: true }
    : {
        id: `n${n}`,
        name: 'islaOS',
        fs: 'ext4',
        size: free,
        mount: st.manual.some((p) => p.mount === '/') ? '' : '/',
        fresh: true,
        format: true,
      };
  return { manual: [...st.manual, part], sel: part.id };
}

export function changePart(st, id, patch) {
  return {
    manual: st.manual.map((p) =>
      p.id === id ? { ...p, ...patch } : p.mount && patch.mount && p.mount === patch.mount ? { ...p, mount: '' } : p,
    ),
  };
}

export const resetManual = (st) => ({ manual: manualOf(st.disk), wiped: [], sel: null });
