# Design: readme-mise-tools

## Context

- `dotfiles/config/mise/config.toml` (as on main at 45efd0f) lists 13 tools:
  - pinned: `go = "1.26"`, `node = "lts"`, `python = "3.13"`,
    `npm:@colbymchenry/codegraph = "1.6.2"`, `npm:@fission-ai/openspec = "1.14.1"`
  - `latest`: delta, direnv, gitleaks, lazygit, rust, shellcheck, starship, vivid
- README.md:224, the Dev row, reads "**mise** (Node LTS + Python 3.13; per
  project: `mise use node@22`)".
- These dotfiles depend on tools from mise:
  - `config/fish/config.fish:6-16`: `mise activate`, then `starship init`,
    `vivid generate umbra` (LS_COLORS) and `direnv hook`, each guarded by
    `command -q`, so a missing tool is skipped without an error.
  - `config/git/config:26-28`: `pager = delta`, `diffFilter = delta --color-only`.
  - `config/lazygit/config.yml:24-27`: lazygit pages diffs through delta.
  - `config/fish/conf.d/mise-shims.fish`: puts the mise shims on PATH for
    non-interactive shells.
- direnv is also installed by dnf (`scripts/system.sh:123`), so the fish
  direnv hook works without mise.
- `scripts/user.sh:220`: the step runs `mise install -y` against
  `~/.config/mise/config.toml`.
- `mise upgrade` (2026.10.11) keeps the configured range: `latest` tools move
  to their newest release, `go 1.26` and `python 3.13` move to their newest
  patch, `node lts` moves to the current LTS, and the npm CLIs pinned to an
  exact version stay put. `--bump` moves past the range and rewrites the file.
- gitleaks, shellcheck, codegraph and openspec are what the Orca tooling and
  the gate use (shellcheck runs in the gate in `.orca/config.json`).

## Goals / Non-Goals

Goals: the README names every tool in `config.toml` and links the file as the
source of truth; the Shell and Git rows show which tools come from mise;
`mise upgrade` is mentioned.

Non-goals: changing `config.toml`, removing the dnf/mise direnv duplicate,
rewording the user.sh step title, or adding a docs-vs-config drift check.

## Design

### Dev row (README.md:224)

Replace `**mise** (Node LTS + Python 3.13; per project: `mise use node@22`)`
with text equivalent to:

> **mise** ([`config.toml`](../../../dotfiles/config/mise/config.toml) is the source of
> truth): runtimes Node LTS, Python 3.13, Go 1.26, Rust; CLI tools starship,
> lazygit, delta, vivid, direnv, shellcheck, gitleaks, and the npm CLIs
> codegraph and openspec (used by Orca). The prompt, git's pager and file
> colours come from mise. `mise upgrade` updates them within the pinned
> versions; per project: `mise use node@22`

The wording may be adjusted to fit the table cell. What must hold: every tool
in `config.toml` is named, the link points to the file, the dependency
sentence and the `mise upgrade` sentence are present, and the `mise use`
example stays.

### Shell row (README.md:222)

Tag each tool mise installs where the row first names it, joining the
tool's existing parenthetical as "(mise; …)" (see Decisions): "Starship prompt
(mise; Umbra, …)", "vivid `LS_COLORS` (mise; Umbra)", "lazygit (mise; `lg`,
…)". The direnv hook is not tagged, since dnf also installs direnv. No other
wording changes.

### Git row (README.md:223)

"delta as pager" becomes "delta (mise) as pager". No other change.

## Verification

- Each tool key in `config.toml` appears in the Dev row:
  `for t in delta direnv gitleaks go lazygit node codegraph openspec python rust shellcheck starship vivid; do grep -n "^| Dev |" README.md | grep -qi "$t" || echo "missing $t"; done`
  prints nothing.
- The link resolves: `test -f dotfiles/config/mise/config.toml`.
- `git diff --stat main` touches only `README.md` and this change's directory.
- `orca-lc gate` passes. It has nothing to check in Markdown, but it is the
  push precondition.

## Decisions

- Name every tool in the Dev row and also link `config.toml` as the source of truth, not just one or the other — decided: propose (delegated: user away)
- Group tools as runtimes and CLI tools in a single Dev-row cell, with no new table row — decided: propose (delegated: user away)
- Mark the tools the shell and git depend on with a short "(mise)" tag in the Shell and Git rows, plus one sentence in the Dev row — decided: propose (delegated: user away)
- Leave the direnv hook untagged, because dnf also installs direnv and the hook works without mise — decided: propose (delegated: user away)
- Describe `mise upgrade` as "updates within the pinned versions", with no `--bump` and no per-tool detail — decided: propose (delegated: user away)
- Name codegraph and openspec as npm CLIs used by Orca — decided: propose (delegated: user away)
- Keep the `scripts/user.sh:220` step title as it is (docs-only scope; README only) — decided: propose (delegated: user away)
- No spec delta: a documentation fix changes no capability — decided: propose (delegated: user away)
- Shell row tags join each tool's existing parenthetical as "(mise; …)" instead of a second "(mise)" parenthetical, to avoid back-to-back brackets (see f6f829c) — decided: apply

## Risks

- The list can drift from `config.toml` again. The link to the file as the
  source of truth limits the damage. A CI drift check is a possible
  follow-up and is outside this change.
