# Tasks: done-notify-comment

## 1. Comment

- [ ] 1.1 In `dotfiles/config/fish/functions/__done_notify_send.fish`, line 1, replace `config.fish` with `conf.d/done-notify.fish`; change nothing else.
- [ ] 1.2 Check: `grep -rn 'config.fish sets' dotfiles/config/fish` prints nothing, and `git diff main -- dotfiles` shows only that line.
