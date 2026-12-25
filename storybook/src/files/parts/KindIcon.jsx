// A file's kind as a glyph in its tint (FileIcons.qml), and the thumbnail Files shows for it: the picture itself, a video's frame with its length, or the kind's glyph on the fill.
import { Glyph } from '../../pill/content/bits.jsx';
import { clockOf } from '../data/format.js';
import { Photo } from './Photo.jsx';

// FileIcons.qml kinds. Proposed: each kind's tint is a theme token
// instead of FileIcons.qml's per-kind hex hues (which Theme.legibleTint
// moves toward the ink), so both themes keep 3:1 without a second palette.
export const kinds = {
  folder: { glyph: 0xf024b, tint: 'accent', word: 'Folder' },
  image: { glyph: 0xf021f, tint: 'warning', word: 'JPEG picture' },
  video: { glyph: 0xf022b, tint: 'attention', word: 'MP4 video' },
  audio: { glyph: 0xf0223, tint: 'attention', word: 'Audio' },
  pdf: { glyph: 0xf0226, tint: 'danger', word: 'PDF document' },
  text: { glyph: 0xf09ee, tint: 'inkDim', word: 'Plain text' },
  archive: { glyph: 0xf05c4, tint: 'warning', word: 'ZIP archive' },
  document: { glyph: 0xf022c, tint: 'accent', word: 'Text document' },
  spreadsheet: { glyph: 0xf021b, tint: 'success', word: 'Spreadsheet' },
  presentation: { glyph: 0xf0227, tint: 'warning', word: 'Presentation' },
  executable: { glyph: 0xf018d, tint: 'success', word: 'Program' },
  other: { glyph: 0xf0214, tint: 'inkDim', word: 'File' },
};

export const kindOf = (item) => kinds[item?.kind] ?? kinds.other;

export function KindIcon({ item, size = 20 }) {
  const k = kindOf(item);
  return <Glyph code={k.glyph} size={size} color={`var(--isla-${k.tint})`} />;
}

// The grid's thumbnail `width` x `height` at `radius`.
export function Thumb({ item, width, height, radius = 10 }) {
  if (item.photo) {
    return (
      <span style={{ position: 'relative', display: 'block', width, height }}>
        <Photo photo={item.photo} width={width} height={height} radius={radius} />
        {item.kind === 'video' && item.duration ? (
          <span
            style={{
              position: 'absolute',
              right: 6,
              bottom: 6,
              height: 18,
              padding: '0 6px',
              borderRadius: 9,
              background: 'var(--isla-overlay)',
              color: 'var(--isla-ink)',
              fontSize: 11,
              fontWeight: 700,
              lineHeight: '18px',
              fontVariantNumeric: 'tabular-nums',
            }}
          >
            {clockOf(item.duration)}
          </span>
        ) : null}
      </span>
    );
  }
  const folder = item.kind === 'folder';
  return (
    <span
      style={{
        display: 'grid',
        placeItems: 'center',
        width,
        height,
        borderRadius: radius,
        background: folder ? 'transparent' : 'var(--isla-fill)',
      }}
    >
      <KindIcon item={item} size={folder ? Math.round(height * 0.62) : Math.round(height * 0.4)} />
    </span>
  );
}
