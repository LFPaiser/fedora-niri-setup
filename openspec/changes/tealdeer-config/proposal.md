# tealdeer: `tldr` works out of the box, in Umbra colours

Ticket: FDRN-175 (GitHub issue #175)

## Why

`scripts/system.sh:123` installs tealdeer, but nothing downloads its page
cache and there is no config. On a fresh install the first `tldr` call fails
with `Page cache not found. Please run tldr --update to download the cache.`,
and pages use the default ANSI colours instead of Umbra.

## What Changes

- Add `dotfiles/config/tealdeer/config.toml`. The existing "Config files ->
  ~/.config" step of `scripts/user.sh` installs it to
  `~/.config/tealdeer/config.toml`, the path tealdeer 1.7.3 reads
  (`tldr --show-paths`). It sets:
  - `[updates] auto_update = true` (default interval), so the cache is fetched
    on first use if missing and refreshed after that;
  - a `[style]` block in Umbra truecolour: description cream, command name
    amber, example code lilac, example variable yellow.
- Add a "tealdeer: tldr page cache" step to `scripts/user.sh` that runs
  `tldr --update` through the `try` helper, so the cache is there before the
  first call and a failed download is listed at the end like the other
  network steps.

## Out of scope

- Other tealdeer options (compact/raw output, custom pages, update interval).
- Changes to what `system.sh` installs.
