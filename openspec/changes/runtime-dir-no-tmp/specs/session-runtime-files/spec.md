## Purpose

Defines where the session scripts (`osd`, `record`, `weather.sh`) keep their
runtime files, so another local user cannot redirect them through a shared
directory.

## ADDED Requirements

### Requirement: Runtime files live only in the session runtime directory

The session scripts SHALL create, read and write their runtime files (FIFOs and state files) only under `$XDG_RUNTIME_DIR`, and SHALL NOT use `/tmp` or any other shared directory for them.

#### Scenario: Normal session
- **WHEN** `osd`, `record` or `weather.sh` runs inside the niri session with `XDG_RUNTIME_DIR` set
- **THEN** its runtime file is under `$XDG_RUNTIME_DIR` and it works as before

### Requirement: No session runtime directory means refusal

When `XDG_RUNTIME_DIR` is unset or empty, each session script SHALL exit with a non-zero status and a message on stderr. It SHALL exit before it changes audio or brightness, starts or signals a recorder, or reads or writes its runtime file.

#### Scenario: osd outside a session
- **WHEN** `env -u XDG_RUNTIME_DIR ~/.local/bin/osd volume-up` runs
- **THEN** it exits non-zero with a message naming `XDG_RUNTIME_DIR`, the volume is unchanged, and nothing is created in `/tmp`

#### Scenario: record outside a session
- **WHEN** `record` runs with any argument and `XDG_RUNTIME_DIR` is unset
- **THEN** it exits non-zero with the message, and does not read, write or remove `/tmp/record`

#### Scenario: weather.sh outside a session
- **WHEN** `weather.sh next` runs with `XDG_RUNTIME_DIR` unset
- **THEN** it exits non-zero with the message, and writes no provider file
