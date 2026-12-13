# Design: done-notify-comment

## Context

Refreshed against `main` at 45efd0f (2026-12-13): the stale comment is still
at `__done_notify_send.fish:1`, and `conf.d/done-notify.fish:7` is the only
place that sets `__done_notification_command`. No other file in the repo
mentions `__done_notify_send` or names config.fish as the setter.

## Design

Line 1 becomes:

```fish
# Notification for the `done` plugin (conf.d/done-notify.fish sets it as __done_notification_command).
```

The path is written relative to the fish config directory, as the old
comment wrote `config.fish`.

## Decisions

- Wording: replace only `config.fish` with `conf.d/done-notify.fish`, keeping the rest of the line. — propose (delegated: user away)
- No spec delta: a comment change states no requirement. — propose (delegated: user away)
- Scope: line 1 only; no other stale reference exists to fix alongside it. — propose (delegated: user away)
