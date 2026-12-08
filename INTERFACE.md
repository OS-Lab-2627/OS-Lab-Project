# INTERFACE.md — the contract between the Collector and the Monitor

This file is given to you. You may not change it.

## Folder layout (both halves share this)

```
intake/                 new data files arrive here           (A reads)
processed/              clean output                         (A writes)
quarantine/             files that failed the quality gate   (A writes)
state/
  events.log            THE HANDOVER FILE  (A appends, B reads)
  processed.list        files A has already handled          (A only)
  monitor.offset        how far B has read                   (B only)
  alerts.state          B's alert state machine              (B only)
  outbox/               B's unsent messages                  (B only)
reports/                                                     (B writes)
logs/
  collector.log                                              (A writes)
  monitor.log                                                (B writes)
config/
  collector.conf  schema.conf                                (A reads)
  monitor.conf    rules.conf                                 (B reads)
```

A never writes outside its columns above. B never writes to `events.log`.

## The event line

One line per event, appended to `state/events.log`. Seven fields, separated by `|`.

```
TIMESTAMP|EVENT_TYPE|FILE|TOTAL|ACCEPTED|REJECTED|DETAIL
```

| Field | Meaning |
|---|---|
| TIMESTAMP  | `YYYY-MM-DDTHH:MM:SS`, local time |
| EVENT_TYPE | one of the six types below |
| FILE       | file name only, no path; `-` when not about a file |
| TOTAL      | data rows in the file, excluding the header; `0` if unknown |
| ACCEPTED   | rows written to `processed/` |
| REJECTED   | rows that failed validation |
| DETAIL     | `key=value` pairs separated by `;`, or `-` |

### The six event types

| Type | When A writes it |
|---|---|
| `RUN_START`        | first line of every run |
| `RUN_END`          | last line of every run |
| `FILE_OK`          | file validated and accepted |
| `FILE_QUARANTINED` | rejection rate above the gate |
| `SCHEMA_DRIFT`     | header does not match `schema.conf` |
| `FILE_EMPTY`       | file has no data rows |

### Examples

```
2026-12-09T10:04:08|RUN_START|-|0|0|0|-
2026-12-09T10:04:09|FILE_OK|export_01.csv|20|18|2|rate=10
2026-12-09T10:04:10|FILE_QUARANTINED|export_02.csv|20|6|14|rate=70;gate=20
2026-12-09T10:04:11|SCHEMA_DRIFT|export_03.csv|0|0|0|expected=4;found=5
2026-12-09T10:04:11|FILE_EMPTY|export_04.csv|0|0|0|-
2026-12-09T10:04:12|RUN_END|-|60|24|16|files=4
```

## Rules both sides must honour

1. `events.log` is **append-only**. B must never modify it.
2. A line, once written, never changes.
3. A must be safe to run twice — the second run adds `RUN_START`/`RUN_END` and nothing else.
4. B must be safe to run twice — the second run sends nothing new.
5. Unknown `EVENT_TYPE` values must be ignored by B, not crash it.

## Running the two halves together

Each of you keeps your own repository. You never merge them. At the end, make a
scratch folder containing both scripts and both sets of config:

```
./integrate.sh <collector-repo-url> <monitor-repo-url> demo
cd demo
./collector.sh        # the Collector half
cat state/events.log  # the handover file
./monitor.sh          # the Monitor half
```

This works because the two roles own **differently named files**:

| Collector owns | Monitor owns |
|---|---|
| `collector.sh` | `monitor.sh` |
| `config/collector.conf` | `config/monitor.conf` |
| `config/schema.conf` | `config/rules.conf` |
| `state/processed.list` | `state/monitor.offset` |
| | `state/alerts.state` |

Nothing clashes, so both halves can sit in one folder and share `state/events.log`
without either of you editing the other's files.
