# Tasks: btop-update-ms

## 1. user.sh
- [x] 1.1 Rewrite the btop step in `scripts/user.sh` as in design.md: a set-or-append helper, used for `color_theme = "umbra"` and `update_ms = 2000`; step title and comment name the refresh rate
- [x] 1.2 Run the step's lines against three scratch `btop.conf` states (missing; btop-written with `update_ms = 300` and another theme; neither key) with `HOME` in a scratch dir, plus a second run on each; each ends with one line per key and other lines untouched

## 2. Docs
- [ ] 2.1 `README.md` Shell row: mention btop's 2 s refresh

## 3. Verify
- [ ] 3.1 Run the Orca gate (`orca-lc gate`)
- [ ] 3.2 Leave the VM check (re-run, `grep update_ms`, btop window CPU well under 5 %) for the user; note it in the report
