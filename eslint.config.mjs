import js from "@eslint/js";
import globals from "globals";

export default [
  {
    // Copied from node_modules by scripts/copy-assets.mjs.
    ignores: ["src/js/cm-chessboard/", "src/cm-chessboard-assets/"],
  },
  js.configs.recommended,
  {
    files: ["src/**/*.js"],
    languageOptions: { globals: globals.browser },
  },
  {
    files: ["scripts/**/*.{js,mjs}", "*.config.{js,mjs}"],
    languageOptions: { globals: globals.node },
  },
  {
    files: ["test/**/*.js"],
    languageOptions: { globals: { ...globals.node, ...globals.vitest } },
  },
];
