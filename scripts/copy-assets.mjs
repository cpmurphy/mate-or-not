// Copies cm-chessboard's runtime files out of node_modules into src/.
// Usage: node scripts/copy-assets.mjs [assets|js]   (no argument copies both)
import { cpSync, statSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const pkg = join(root, "node_modules", "cm-chessboard");

function copy(from, to, exts) {
  cpSync(join(pkg, from), join(root, to), {
    recursive: true,
    filter: (src) =>
      !exts || statSync(src).isDirectory() || exts.some((ext) => src.endsWith(ext)),
  });
}

const [what] = process.argv.slice(2);
if (!what || what === "assets") copy("assets", "src/cm-chessboard-assets", [".css", ".css.map", ".svg"]);
if (!what || what === "js") copy("src", "src/js/cm-chessboard");
