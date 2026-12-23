# Design: mpv-ytdl-format-cap

## Context

- `dotfiles/config/mpv/mpv.conf:13`: `ytdl-format=bestvideo[height<=?1080]+bestaudio/best`.
- `scripts/user.sh:82-93` installs every file under `dotfiles/config` into
  `~/.config` with `install_file`; mpv.conf has no `@HOME@`, so it is copied as is.
- `scripts/system.sh:134-137` installs `mpv` and `yt-dlp` from Fedora/RPM Fusion.
- yt-dlp format syntax: `/` separates fallbacks tried left to right; `best`
  selects the best single file holding both video and audio; `[height<=?1080]`
  keeps formats at or under 1080 and those whose height is unknown (the `?`).

## Approach

Replace line 13 with:

```
ytdl-format=bestvideo[height<=?1080]+bestaudio/best[height<=?1080]/best
```

Order of preference: split streams at ≤1080p merged; else a combined stream at
≤1080p (or of unknown height); else the best combined stream at any height.

## Decisions

- D1 Format string: `bestvideo[height<=?1080]+bestaudio/best[height<=?1080]/best`, as the issue proposes; the trailing `/best` keeps playback working when a site has nothing ≤1080p, at the cost of an uncapped stream in that rare case. — propose (delegated: user away)
- D2 Keep the `?` (unknown height passes) in the new selector, matching the existing video selector; dropping it would make sites that report no height fall through to the uncapped `/best`. — propose (delegated: user away)
- D3 No `[vcodec!^=av01]` exclusion in this change. The issue makes it conditional on hardware without AV1 decode, and the dotfiles are shared by the VM and real hardware; excluding AV1 everywhere changes what AV1-capable machines play. Left as a follow-up. — propose (delegated: user away), **needs user confirmation** (user-visible behaviour the issue leaves open)
- D4 Verification is manual, not a new test: on the changed line, `yt-dlp -f '<format>' --simulate --print '%(format_id)s %(height)s' <URL>` against a source offering only combined streams above 1080p, and the same through `mpv --ytdl-raw-options=format='<format>'` per the issue's Done when. No repo test parses mpv.conf, and the gate (shellcheck + Python parse) does not cover it. — propose (delegated: user away)
- D5 Comment on the line: none added; mpv.conf carries one header comment only, and the selector reads as its own explanation. — propose (delegated: user away)

## Risks

- A site whose combined streams all exceed 1080p still plays uncapped (D1). Accepted.
