# Docs: README names what mise installs

Ticket: FDRN-203 (GitHub issue #203)

## Why

README.md's Dev row says mise brings "Node LTS + Python 3.13". But
`dotfiles/config/mise/config.toml` installs 13 tools: Node, Python, Go and
Rust, plus delta, direnv, gitleaks, lazygit, shellcheck, starship, vivid and two
npm CLIs (codegraph, openspec). The Shell and Git rows describe the Starship
prompt, vivid colours, lazygit and the delta pager without saying they come
from mise. So someone who skips mise, or is tracking down a missing tool,
looks in the wrong place.

## What Changes

README.md only:

- Dev row: the mise entry names every tool in `config.toml`, grouped as
  runtimes and CLI tools. It links the file as the source of truth, keeps the
  per-project example (`mise use node@22`) and says how `mise upgrade` works.
- Shell row: tags Starship, vivid and lazygit as installed by mise.
- Git row: tags delta, git's pager, as installed by mise.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This is a documentation fix and changes no behaviour.

## Impact

- `README.md`: three table rows.
- `openspec/changes/readme-mise-tools/`: this change's artifacts.
- No change to scripts, dotfiles, `config.toml` or the gate.
