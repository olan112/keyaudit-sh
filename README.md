# keyaudit-sh

Audits shell profiles for exported variables whose names look like secrets.
Each candidate is classified as low, medium, or high severity, values are
redacted in the report, and the exit code reflects whether anything crossed
the threshold.

## Quick start

    ./bin/keyaudit --profile ~/.bashrc --severity medium

    /home/u/.bashrc:12  high   GITHUB_TOKEN = gh****ue
    /home/u/.bashrc:13  high   DB_PASSWORD = hu****r2

## Options

| Flag | Default | Meaning |
| --- | --- | --- |
| `-p, --profile PATH` | `~/.bashrc`, `~/.bash_profile`, `~/.profile` | Profile to audit; repeat the flag for several files |
| `--format FORMAT` | `text` | `text` or `json` |
| `-s, --severity LEVEL` | `low` | Minimum severity to report: `low`, `medium`, `high` |
| `-c, --config PATH` | `keyaudit.toml` | File providing default `threshold` and `format` |
| `-h, --help` | | Usage text |

Command-line flags win over values loaded from the config file.

## Severity rules

| Level | Name pattern |
| --- | --- |
| high | `SECRET`, `TOKEN`, `PASSWORD`, `PRIVATE_KEY`, `CREDENTIAL`, `API_KEY` |
| medium | `KEY`, `AUTH`, `CERT`, `SALT`, `DSN`, `CONN` |
| low | `URL`, `HOST`, `USER`, `ENDPOINT` |

Names such as `PATH`, `HOME`, `SHELL`, `TERM`, `LANG`, `EDITOR`, `PAGER`, and
`XDG_*` are ignored before classification.

## JSON output

    ./bin/keyaudit --profile ~/.profile --format json

    {"threshold":"low","findings":[{"file":"/home/u/.profile","line":4,"name":"API_KEY","severity":"high","value":"sk****99"}]}

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | No findings at or above the threshold |
| 1 | At least one finding at or above the threshold |
| 2 | Usage error or unreadable profile |

## Tests

    ./tests/run_tests.sh

The suite builds throwaway profiles in a temporary directory and checks exit
codes, redaction, JSON shape, and threshold filtering.

## Limitations

Matching is name-based only; a secret stored under an innocuous name is missed.
Assignments are recognised when they appear as `NAME=value` or
`export NAME=value` on a single line. Values are always redacted, so a report
can be attached to a ticket without leaking the original text.
