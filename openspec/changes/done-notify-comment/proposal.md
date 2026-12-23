# fish: point __done_notify_send's header at conf.d/done-notify.fish

Ticket: FDRN-185 (GitHub issue #185)

## Why

`dotfiles/config/fish/functions/__done_notify_send.fish:1` says config.fish
sets it as `__done_notification_command`. Nothing in config.fish does: the
only assignment is `dotfiles/config/fish/conf.d/done-notify.fish:7`. A reader
following the comment looks in the wrong file.

## What Changes

- `dotfiles/config/fish/functions/__done_notify_send.fish`, line 1 only:
  `config.fish sets it` becomes `conf.d/done-notify.fish sets it`.
- No code, behaviour or other comment changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change is a comment; no requirement changes.

## Impact

- Changed: `dotfiles/config/fish/functions/__done_notify_send.fish` (comment).
- New: `openspec/changes/done-notify-comment/`.
