// Isla's English texts, and Qt's translation globals answering with them, for tests that run the shell's .js files.
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const folder = fileURLToPath(new URL("../../packages/isla-native/i18n/text", import.meta.url));

/** { key: text } of one language; plurals are { one, other }. */
export function texts(language = "en") {
  const files = readdirSync(join(folder, language)).filter((name) => name.endsWith(".json"));
  return Object.assign({}, ...files.map((name) => JSON.parse(readFileSync(join(folder, language, name), "utf8"))));
}

/** qsTrId and QT_TRID_NOOP as the shell has them in `language`; an unknown key comes back as it is, like Qt's. */
export function qt(language = "en") {
  const words = texts(language);
  const english = language === "en" ? words : texts();
  const find = (key) => (key.startsWith("en:") ? english[key.slice(3)] : words[key]) ?? key;
  const one = (n) => (language.startsWith("pt") ? n < 2 : n === 1);
  return {
    QT_TRID_NOOP: (key) => key,
    qsTrId(key, n) {
      const text = find(key);
      if (typeof text === "string") return text;
      return (one(n) ? text.one : text.other).replaceAll("%n", String(n));
    },
  };
}
