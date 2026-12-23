# Shiki grammars

Extra syntax-highlighting grammars loaded by `astro.config.mjs`.

- `tlaplus.tmLanguage.json` (`tla`) and `tlaplus-cfg.tmLanguage.json` (`tla-cfg`) come from
  [tlaplus/vscode-tlaplus](https://github.com/tlaplus/vscode-tlaplus) (`languages/tlaplus-grammar.json`
  and `languages/cfg-grammar.json`), MIT licensed -- see `LICENSE-vscode-tlaplus`.
  Local changes: `name` set to the Shiki language id, and the TLA+ grammar's top-level
  patterns include the module-body patterns, so fragments (no `---- MODULE ----` header)
  get highlighted too.
