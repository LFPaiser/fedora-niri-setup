# Tasks: tealdeer-config

## 1. Config
- [x] 1.1 Add `dotfiles/config/tealdeer/config.toml` as in design.md (auto_update, four Umbra styles)
- [x] 1.2 Check it with a scratch config dir: `TEALDEER_CONFIG_DIR=<dir> tldr --color always tar` prints 24-bit SGR codes for the four colours (cream description `38;2;253;240;220`, amber, lilac, yellow), no config parse error

## 2. user.sh
- [ ] 2.1 Add the "tealdeer: tldr page cache" step after "bat + delta: Umbra syntax theme", running `tldr --update` through `try "tldr cache"`
- [ ] 2.2 `bash -n scripts/user.sh` and `ci/shellcheck.sh` pass

## 3. Verify
- [ ] 3.1 Run the Orca gate (`orca-lc gate`)
- [ ] 3.2 Leave the fresh-install check (`tldr tar` in Umbra colours with no manual step) for the user's next VM install; note it in the report
