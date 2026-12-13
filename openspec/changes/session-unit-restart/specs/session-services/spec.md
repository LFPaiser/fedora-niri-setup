## Purpose

Defines how the session services that keep the desktop safe and usable
(swayidle, cliphist, the notification daemon) behave when they crash: they
keep restarting through a crash loop, and when they give up the user is told.

## ADDED Requirements

### Requirement: Session services survive a crash loop

`swayidle.service`, `cliphist.service` and the chosen notification daemon
(`swaync.service` or `mako.service`) SHALL restart after a crash with a delay
of 2 s and SHALL tolerate up to 20 starts in 60 s before giving up.

#### Scenario: Repeated crashes
- **WHEN** `systemctl --user kill -s SEGV swayidle` is run 10 times in a row
- **THEN** `systemctl --user is-active swayidle` reports `active`
- **AND** no `notify-failed@` notification is shown

#### Scenario: Slow start at login
- **WHEN** a service crashes on start for its first few attempts and then starts
- **THEN** it ends up running without the user doing anything

### Requirement: A service that gives up is reported

Each of these services SHALL trigger `notify-failed@<unit>.service` only when it
stops restarting and enters the `failed` state, not on each automatic restart, and that unit SHALL show a critical notification
naming the failed unit and the command to restart it.

#### Scenario: Permanently broken service
- **WHEN** a service's `ExecStart` cannot run (for example a drop-in pointing it at a missing binary) and its restarts exhaust the start limit
- **THEN** the service is `failed` and a critical notification names it within about a minute

#### Scenario: Notification daemon is the failed unit
- **WHEN** the notification daemon itself enters `failed`
- **THEN** `notify-failed@` runs and its failure to deliver is recorded in the user journal; nothing else is required
