# Tasks: osd-nonblocking-fifo

## 1. osd
- [x] 1.1 Replace `show()` in `dotfiles/local-bin/osd` with the read-write form from design.md: return 0 when `$fifo` is not a FIFO, otherwise open it with `3<>` and write `$1` to fd 3

## 2. Verification
- [ ] 2.1 `orca-lc gate` passes; `shellcheck dotfiles/local-bin/osd` adds no new warnings over main
- [ ] 2.2 Scratch harness in the session scratchpad: copy `osd` with the `fifo=` line pointed at a scratch path, and stub `wpctl` and `brightnessctl` on `PATH` (so the real volume is untouched). Run `volume-up` (or `brightness-up`) 20 times per case and after each case check `pgrep -fc '<copy path>'` = 0:
  - FIFO with no reader: every run exits 0 within a second
  - FIFO with `tail -f` reading into a file: the file holds the 20 values in order
  - no FIFO file: every run exits 0
- [ ] 2.3 Manual, for the user (not done by apply): kill wob (`pkill -x wob`), press Volume+ / Volume− 20 times, confirm the volume changes and `pgrep -fc 'osd volume'` = 0; then run `~/.local/bin/osd daemon &` (or log in again) to get the OSD back
