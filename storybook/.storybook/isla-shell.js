// Vite plugin that serves the shell's own sources to the stories: QML `.pragma library` scripts as ES modules, and QML property defaults as virtual modules.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

export const shellDir = fileURLToPath(new URL('../../shell', import.meta.url));

// The virtual modules and the QML file each one reads, with the property
// type it collects: the palette's brand roles and Theme's font names.
const virtuals = {
  'virtual:isla-palette': { file: 'services/theme/ThemeColors.qml', type: 'string' },
  'virtual:isla-fonts': { file: 'services/state/Theme.qml', type: 'string' },
};

// `property <type> name: "value"` lines of a QML file, as an object.
function qmlStrings(path, type) {
  const text = readFileSync(path, 'utf8');
  const pattern = new RegExp(`property ${type} (\\w+): "([^"]*)"`, 'g');
  return Object.fromEntries([...text.matchAll(pattern)].map((m) => [m[1], m[2]]));
}

// A `.pragma library` script as an ES module: its `.import "x.js" as X`
// lines become imports, and every top-level name is exported.
function libraryModule(code) {
  const body = code
    .replace(/^\.pragma library$/m, '')
    .replace(/^\.import "([^"]+)" as (\w+)$/gm, 'import * as $2 from "./$1";');
  const names = [...body.matchAll(/^(?:function|var|let|const)\s+(\w+)/gm)].map((m) => m[1]);
  return `${body}\nexport { ${names.join(', ')} };\n`;
}

export function islaShell() {
  return {
    name: 'isla-shell',
    enforce: 'pre',
    resolveId(id) {
      return virtuals[id] ? `\0${id}` : null;
    },
    load(id) {
      const virtual = virtuals[id.slice(1)];
      if (!id.startsWith('\0') || !virtual) return null;
      const path = `${shellDir}/${virtual.file}`;
      this.addWatchFile(path);
      return `export default ${JSON.stringify(qmlStrings(path, virtual.type))};`;
    },
    transform(code, id) {
      if (!id.startsWith(shellDir) || !id.endsWith('.js') || !/^\.pragma library$/m.test(code)) return null;
      return { code: libraryModule(code), map: null };
    },
  };
}
