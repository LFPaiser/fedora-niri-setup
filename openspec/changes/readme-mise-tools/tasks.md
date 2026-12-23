# Tasks: readme-mise-tools

## 1. README
- [x] 1.1 Dev row (README.md:224): replace the mise entry as in design.md (every tool, link to `config.toml`, dependency sentence, `mise upgrade`, keep `mise use node@22`)
- [x] 1.2 Shell row (README.md:222): tag Starship, vivid and lazygit with "mise" in their parenthetical ("(mise; …)"); leave the direnv hook untagged
- [x] 1.3 Git row (README.md:223): "delta (mise) as pager"

## 2. Verify
- [x] 2.1 Run the tool-name loop from design.md's Verification: it prints nothing
- [x] 2.2 `git diff --stat main` lists only README.md and `openspec/changes/readme-mise-tools/`
- [x] 2.3 Run the Orca gate (`orca-lc gate`)
