# bat: render the Umbra theme's italics

Ticket: FDRN-178 (GitHub issue #178)

## Why

`dotfiles/config/bat/themes/Umbra.tmTheme` sets `fontStyle italic` on
comments (line 8), `variable.language` (line 17) and `markup.italic` (line 23).
bat drops italics unless `--italic-text=always` is set, and
`dotfiles/config/bat/config` sets only `--theme` and `--style`. So `bat x.sh`
(and `cat`, an abbreviation for `bat --paging=never` in fish) shows comments
in the right dim purple (`#8f6a90`) but upright. JetBrainsMono Nerd Font has
italics, and Ghostty and kitty render them.

## What Changes

- `dotfiles/config/bat/config` gets `--italic-text=always`, with a comment
  line saying why.
- delta is not changed. delta 0.20.1 does not use a theme's italics (checked:
  it emits no italic code for an Umbra comment), and it has no setting to turn
  them on. The issue says to leave delta as it is in that case.

## Capabilities

### New Capabilities
- `bat-theme`: bat shows the Umbra theme's font styles, italics included.

## Impact

- One file: `dotfiles/config/bat/config`. user.sh already installs it to
  `~/.config/bat/config`. The theme is unchanged, so `bat cache --build` is
  not needed again.
- Everything that runs bat with this config gets italics: `cat`, and fzf
  previews that call bat.
- No new packages. The gate (shellcheck, Python syntax) does not cover this
  file. The change is checked by hand (tasks.md 2.1).
