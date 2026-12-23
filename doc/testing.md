# Testing

`just ci` runs local formatting, lint, type checks, and both target suites using the configured local toolchain. GitHub CI separately tests Gleam 1.14.0 / OTP 27 / Node 22 on Ubuntu and the latest Gleam 1.x on Linux, macOS, and Windows. The local recipe does not run that CI matrix, nightly repetitions, or mutation testing.

## Public behavior and independent expectations

Tests under `test/` cover state machines, cron and all seven recurrence frequencies, civil schedules, generic and built-in events, filesystem snapshots and differences, every iCalendar component, and deterministic retry decisions. Public calls assert concrete outputs, validation errors, and state transitions. The API consolidation retains these checks while replacing old wrapper calls and private-plan access.

Boundary tests include negative and zero years, leap centuries, exact arithmetic at the JavaScript safe-year limits, nanosecond rejection, and core Duration admission. Huge-interval expectations use independently calculated Gregorian-cycle remainders. Distant COUNT and UNTIL cases check remaining occurrences instead of only comparing two library entry points. A search-limit error is distinct from a completed sequence.

Calendar tests preserve parameters, DATE/floating/UTC/TZID forms, repeated-value order, setter resets, unknown components, embedded U+FEFF, and 75-byte UTF-8 folding. Encoding tests distinguish typed TEXT newline normalization from rejection of physical newlines in non-TEXT fields. Date admission covers every component field that consumes a typed DateTime.

Retry tests retain seeded jitter sequences, caps, total-attempt limits, permanent-failure priority, and cumulative overflow. Filesystem tests cover path validation, content hash precedence, rename identities, ambiguous hardlinks, overwrites, operation masks, and stable ordering. No test expects the library to read a clock, watch files, or sleep.

## Public API

`test/public_api.txt` lists every public type, constructor, constant and function signature, written by `scripts/public_api.py` from `gleam export package-interface`. CI and `just public-api-check` fail when the API no longer matches the file, so a removed function, a changed signature or a new constructor shows up in review. After an intended change, run `just public-api-update` and commit the file.

## Generated properties and differential checks

Metamon exercises state-machine determinism and parity, schedule behavior, retry decisions, and iCalendar round trips. Round-trip expectations respect documented normalization: typed TEXT line endings become LF when encoded, while stored values remain unchanged.

Cron differential tests compare next-occurrence search with a minute-by-minute scan over bounded ranges. Their selector cases include day-of-month/day-of-week OR, month boundaries, leap days, lists, and steps. Literal calendar fixtures and independent arithmetic oracles supplement these comparisons because two paths can share a defect.

Regression reproduction uses external child-process timeouts for old implementations that do not terminate promptly. Those bounds contain the reproduction process; permanent tests assert dates, errors, and sequence state rather than wall-clock speed.

## Nightly runs

`.github/workflows/nightly-property.yml` runs the Erlang suite ten times with `METAMON_RUNS_MULTIPLIER=10`, drawing a fresh seed for each pass. A failure report prints its seed so it can be replayed with `metamon.Config(..metamon.default_config(), seed: Some(seed))` and retained as a regression case.

## Coverage

`gleam run -m metamon/mutation -- coverage` (`just coverage`) runs the tests on the Erlang target with every module under `src/` measured and writes `build/coverage/lcov.info`. It needs Gleam 1.19 or later, newer than the floor the package supports, because older compilers do not keep the Gleam line numbers that `cover` reports. Run `gleam build --target erlang` first (`just coverage` does), since `gleam run -m` of a dependency module does not compile the package. `.github/workflows/coverage.yml` reports it with octocov on pull requests and main. The first run (2026-11-28) reached 94.7% of the lines (2454 of 2590).

## Mutation testing

`gleam run -m metamon/mutation` changes one operator, `!` or boolean literal in a module under `src/` at a time and runs `gleam test --target erlang` on each change. `.github/workflows/mutation.yml` mutates the modules a pull request or push changes and fails on a survivor that `doc/mutation/baseline.json` does not list; the weekly run mutates every module. `just mutation` runs it locally and `just mutation-record` records the baseline. The score is (killed + timed out) / (killed + timed out + lived). Some mutants loop forever and allocate without end; since metamon 0.18.0 a test process that grows past 1 GiB is killed and the mutant counts as killed.

The first run (2026-11-27) scored 73.4% with 178 survivors. Tests were then added for retry caps, jitter against an independent Xorshift32 model and delay overflow at the safe-integer limit; iCalendar date and time components at their bounds, folding at exactly 75 octets and at UTF-8 boundaries, physical line numbers, the VALUE parameter and local DTSTART in a VTIMEZONE; cron field separators, single-value ranges, step spans, the value 7 outside day of week and missing operands; RRULE ordinal weekdays, extreme negative ordinals, UNTIL in year 9999, month 0, empty parts, COUNT with an exclusive boundary, intervals and occurrences across the 400-year Gregorian cycle and sub-daily phases, with expected values from python-dateutil; and daily steps through a leap year. The score rose to 89.8%.

After the iCalendar and cron fixes of 2026-12-24 the score is 90.4% with 55 survivors. On Erlang they give the same results, except when a search runs out of its work limit at that exact step or a COUNT query spans 280 million years or more:

- Code for JavaScript only (24): the exact-integer and year-joining checks of the civil calendar, which only matter where integers are doubles.
- Branches that earlier checks rule out, or changes with no effect (5): a relative path without segments, day and ordinal 0 rejected by validation, deleting a missing key, and periods longer than a day that always start at second 0.
- Boundaries where both branches agree (4): a delay exactly at its cap, a modulo of 1, values already inside their field, and seconds that are normalised anyway.
- Shortcuts that only change the amount of work (13): the fixed-step fast path, early cut-offs in the time search, an over-counted COUNT that still reaches its limit, the skip-ahead guard, and one unit of the search budget.
- Stop conditions another check repeats (9): extra empty periods scanned before UNTIL or the calendar cycle stops the search, and the count of empty days after which a cron search gives up. Every valid cron expression has an occurrence since `7/N` selects days, so no search reaches that count.

<!-- mutation:start -->
| Module | Killed | Lived | Timed out | Score |
|---|---:|---:|---:|---:|
| `automata` | 515 | 54 | 0 | 90.5% |
| `automata/retry/internal/prng` | 1 | 1 | 0 | 50.0% |
| all | 516 | 55 | 0 | 90.4% |
<!-- mutation:end -->
