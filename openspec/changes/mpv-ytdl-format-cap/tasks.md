# Tasks: mpv-ytdl-format-cap

## 1. Config

- [ ] 1.1 In `dotfiles/config/mpv/mpv.conf`, replace line 13 with
  `ytdl-format=bestvideo[height<=?1080]+bestaudio/best[height<=?1080]/best`
  (design D1, D2). No other line changes.

## 2. Verify

- [ ] 2.1 Run `orca-lc gate` (it does not read mpv.conf; it must still pass).
- [ ] 2.2 Manual (design D4), needs network: against a source offering only
  combined streams with heights above and at or under 1080p, run
  `yt-dlp -f 'bestvideo[height<=?1080]+bestaudio/best[height<=?1080]/best' --simulate --print '%(format_id)s %(height)s' <URL>`
  and confirm the height printed is ≤ 1080; then
  `mpv --ytdl-raw-options=format='…same string…' <URL>` plays at ≤1080p.
  Record the URL and output in the commit body, or state that it was not run
  and why.
