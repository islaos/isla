// Prettier plugin for QML's JavaScript: reads `.pragma` and `.import` lines as comments and writes them back as they were.
import { createRequire } from "node:module";
import { realpathSync } from "node:fs";

// Prettier runs from the Nix store, so its own modules are found from the running program.
const require = createRequire(realpathSync(process.argv[1]));
const { parsers: babel } = require("prettier/plugins/babel");
const { printers: estree } = require("prettier/plugins/estree");

const MARK = "//qml:";
const DIRECTIVE = /^\.(?=(?:pragma|import)\b)/gm;

const masked = (text) => text.replace(DIRECTIVE, `${MARK}.`);

export const parsers = {
  "qml-js": { ...babel.babel, astFormat: "qml-estree", preprocess: masked },
};

export const printers = {
  "qml-estree": {
    ...estree.estree,
    printComment(path, options) {
      const line = options.originalText.slice(options.locStart(path.node), options.locEnd(path.node));
      return line.startsWith(MARK) ? line.slice(MARK.length) : estree.estree.printComment(path, options);
    },
  },
};
