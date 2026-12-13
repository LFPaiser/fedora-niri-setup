# Tasks: runtime-dir-no-tmp

## 1. Remove the /tmp fallback
- [ ] 1.1 `dotfiles/local-bin/osd:8`: change `:-/tmp` to `:?not set (no login session); refusing to fall back to /tmp`
- [ ] 1.2 `dotfiles/local-bin/record:9`: the same change, keeping the trailing comment
- [ ] 1.3 `dotfiles/config/waybar/scripts/weather.sh:25`: the same change

## 2. Verify
- [ ] 2.1 `grep -rn ':-/tmp' dotfiles/ scripts/` prints nothing
- [ ] 2.2 `env -u XDG_RUNTIME_DIR dotfiles/local-bin/osd volume-up` exits non-zero with the message. Check that the volume is unchanged (`wpctl get-volume @DEFAULT_AUDIO_SINK@` before and after) and that `/tmp/wob.sock` does not exist
- [ ] 2.3 `env -u XDG_RUNTIME_DIR dotfiles/local-bin/record status` and `env -u XDG_RUNTIME_DIR sh dotfiles/config/waybar/scripts/weather.sh next` exit non-zero with the message, and `/tmp/record` and `/tmp/waybar-weather-provider` do not exist
- [ ] 2.4 With `XDG_RUNTIME_DIR` set: `dotfiles/local-bin/record status` prints the idle JSON, and `osd volume-up` then `osd volume-down` still work
- [ ] 2.5 Run the Orca gate (`orca-lc gate`)
