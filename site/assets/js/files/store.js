// Store: the file system the Desk and the picker share, with its Trash and path index.
(function () {
  'use strict';

  const { F, KB, MB, makeTree } = window.IslaFiles;

  const Store = {
    roots: null,
    trash: [],
    index: new Map(),
    listeners: new Set(),
    init() {
      const { home, usb, backup } = makeTree();
      this.roots = [
        ['~', home],
        ['/media/usb', usb],
        ['/media/backup', backup],
      ];
      this.trash = [
        { node: F('old_lease_2024.pdf', 380 * KB, 'Sep 29', 79, { pages: 3 }), from: '~/Documents/Apartment' },
        { node: F('IMG_2231.jpg', 2.6 * MB, 'Sep 20', 36, { scene: 'garden', dims: '4032 x 3024' }), from: '~/Pictures' },
        { node: F('draft_notes.txt', 1 * KB, 'Sep 12', 21, { lines: ['Nothing worth keeping here.'] }), from: '~/Desktop' },
      ];
      this.reindex();
    },
    reindex() {
      this.index.clear();
      const walk = (node, path, parent) => {
        node.path = path;
        node.parent = parent;
        this.index.set(path, node);
        if (node.dir) node.kids.forEach((k) => walk(k, path + '/' + k.name, node));
      };
      this.roots.forEach(([path, node]) => walk(node, path, null));
      this.trash.forEach((t) => {
        t.node.path = 'trash:///' + t.node.name;
        t.node.parent = null;
        t.node.from = t.from;
        this.index.set(t.node.path, t.node);
      });
    },
    changed() {
      this.reindex();
      this.listeners.forEach((fn) => fn());
    },
    get(path) {
      return this.index.get(path);
    },
    files() {
      return Array.from(this.index.values()).filter((n) => !n.dir && !n.path.startsWith('trash:'));
    },
    recent() {
      return this.files()
        .filter((n) => n.path.startsWith('~'))
        .sort((a, b) => b.t - a.t)
        .slice(0, 12);
    },
    list(path) {
      if (path === 'recent:') return this.recent();
      if (path === 'trash:') return this.trash.map((t) => t.node);
      const node = this.get(path);
      return node && node.dir ? node.kids.slice() : [];
    },
    has(dir, name) {
      return dir.kids.find((k) => k.name === name);
    },
    // Nautilus' keep-both names: name (2).ext.
    freeName(dir, name) {
      const dot = name.lastIndexOf('.');
      const stem = dot > 0 ? name.slice(0, dot) : name;
      const ext = dot > 0 ? name.slice(dot) : '';
      for (let n = 2; ; n++) {
        const candidate = `${stem} (${n})${ext}`;
        if (!this.has(dir, candidate)) return candidate;
      }
    },
    detach(node) {
      if (node.path.startsWith('trash:')) this.trash = this.trash.filter((t) => t.node !== node);
      else node.parent.kids = node.parent.kids.filter((k) => k !== node);
    },
    put(dir, node) {
      dir.kids.push(node);
    },
  };
  Store.init();

  Object.assign(window.IslaFiles, { Store });
})();
