# Proposal: mpv-ytdl-format-cap (FDRN-230, issue #230)

## Why

`dotfiles/config/mpv/mpv.conf:13` sets
`ytdl-format=bestvideo[height<=?1080]+bestaudio/best`. The 1080p cap only
applies to the split video+audio branch. When a site offers only combined
(muxed) streams, the `/best` fallback picks the highest resolution with no cap,
for example 4K, and the VM decodes it in software.

## What Changes

- `mpv.conf:13` becomes
  `ytdl-format=bestvideo[height<=?1080]+bestaudio/best[height<=?1080]/best`:
  combined streams are capped at 1080p too, and the bare `/best` stays as the
  last resort so a site with nothing at or under 1080p still plays instead of
  failing.
- Nothing else: no AV1 exclusion, no per-machine variant (see design.md
  Decisions).

## Capabilities

### New Capabilities
- `mpv-playback`: the stream format mpv asks yt-dlp for.

## Impact

- `dotfiles/config/mpv/mpv.conf` only. `scripts/user.sh` copies it to
  `~/.config/mpv/mpv.conf` on the next run; no script changes.
