## Purpose

Defines when `record` treats a screen recording as running, so it never
reports or signals a process that is not the wf-recorder it started.

## ADDED Requirements

### Requirement: Only a live wf-recorder at the stored PID counts as recording

`record` SHALL treat a recording as running only when the process at the PID in its state file exists, can be signalled by the user, and is named `wf-recorder`. Otherwise it SHALL report idle and SHALL NOT send any signal to that PID.

#### Scenario: wf-recorder killed while recording
- **WHEN** wf-recorder is killed with `pkill -9 wf-recorder` during a recording
- **THEN** the next `record status` reports idle
- **AND** the next `record` (or `record region`) removes the state file and starts a new recording

#### Scenario: Stored PID reused by another process
- **WHEN** the state file names a PID that now belongs to a process not named `wf-recorder`
- **THEN** `record status` reports idle
- **AND** `record stop` sends no signal to that process, removes the state file, and exits non-zero

#### Scenario: Recording in progress
- **WHEN** the state file names the live wf-recorder that `record` started
- **THEN** `record status` reports the recording timer
- **AND** `record` sends it SIGINT and waits for it to finish the file
