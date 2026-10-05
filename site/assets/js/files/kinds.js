// File kinds: the glyph, tint, label and app per kind, and the size format.
/*
 * Isla Files, recreated for the web: the Desk that grows out of the pill
 * (Super+E), Quick Look, search, the shelf, print and scan sheets, and the
 * WhatsApp picker that buds under the WhatsApp panel. Layout and sizes
 * follow Isla's files/ QML; the files are samples, nobody's real home.
 *
 * This first script creates `window.IslaFiles`, the namespace the other
 * files/ scripts share; the Desk adds `Isla.Views.files` and the picker
 * script, loaded last, adds `Isla.Files.picker`.
 */
(function () {
  'use strict';

  window.IslaFiles = {};

  // files/FileIcons.qml: a glyph and a tint on black per kind.
  const KINDS = {
    folder: { g: 'folder', tint: '#9db8e0', label: 'Folder' },
    image: { g: 'f_image', tint: '#e8a26b', label: 'Image', app: 'Image Viewer' },
    video: { g: 'f_video', tint: '#c99cf0', label: 'Video', app: 'Videos' },
    audio: { g: 'f_audio', tint: '#d8a0e8', label: 'Audio', app: 'Music' },
    pdf: { g: 'f_pdf', tint: '#ef7a6e', label: 'PDF', app: 'Document Viewer' },
    text: { g: 'f_text', tint: '#cfcfcf', label: 'Text', app: 'Text Editor' },
    sheet: { g: 'f_sheet', tint: '#6cc58a', label: 'Spreadsheet', app: 'LibreOffice Calc' },
    archive: { g: 'f_archive', tint: '#e3c060', label: 'Archive', app: 'Archive Manager' },
    doc: { g: 'f_doc', tint: '#7fa8f0', label: 'Document', app: 'LibreOffice Writer' },
    other: { g: 'f_other', tint: '#bdbdbd', label: 'File', app: 'Text Editor' },
  };
  const EXT = {
    pdf: 'pdf', jpg: 'image', jpeg: 'image', png: 'image', webp: 'image', mp4: 'video', webm: 'video',
    mp3: 'audio', m4a: 'audio', flac: 'audio', txt: 'text', md: 'text', ods: 'sheet', csv: 'sheet',
    zip: 'archive', iso: 'archive', odt: 'doc',
  };
  const kindOf = (name) => EXT[(name.split('.').pop() || '').toLowerCase()] || 'other';
  const K = (e) => KINDS[e.kind] || KINDS.other;
  const PRINTABLE = new Set(['pdf', 'image', 'text']);
  const MEDIA = new Set(['image', 'video']);

  function fmtSize(b) {
    if (b < 1024) return b + ' bytes';
    if (b < 1024 * 1024) return Math.round(b / 1024) + ' KB';
    if (b < 1024 * 1024 * 1024) return (b / 1048576).toFixed(1) + ' MB';
    return (b / 1073741824).toFixed(1) + ' GB';
  }
  const KB = 1024, MB = 1048576;

  Object.assign(window.IslaFiles, { KINDS, EXT, kindOf, K, PRINTABLE, MEDIA, fmtSize, KB, MB });
})();
