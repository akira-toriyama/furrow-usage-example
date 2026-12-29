# furrow-usage-example

A [furrow](https://github.com/akira-toriyama/furrow) board at working
scale, kept so a Claude Code session can read a real one instead of a
hello-world. The subject is a one-day restaurant — rent a kitchen, seat
twelve friends, serve five courses on 2026-11-21 — planned as five epics
that depend on one another (venue → menu → prep → day-of → wrap-up), a
hundred tasks, 181 dependency edges, dated work, checklists, external
waits, and a recurring task. The dinner is fictional; the board is not.

## What to read it for

1. **Whether a session that has never seen the board can act on it.**
   [docs/drills.md](docs/drills.md) hands four fresh sessions four
   requests — orient, unblock, reschedule, invalidate — read-only, and
   counts where each one stops. The logs are under
   [docs/drills/runs/](docs/drills/runs/); the results table in
   docs/drills.md is the score. It is not a success story: the first run
   under the protocol stopped 75 times, 5 of them on something `furrow
   lint` reports, and most of the rest on this board's own content — the
   logs name the rows. Read them to see where a real board trips an
   agent, and what removed each trip.
2. **How an epic with a dependency graph is assembled.** The tasks carry
   `value`, `effort`, `start` or `due`, checklists and cross-epic deps;
   building them one `furrow add` at a time took a hand-kept key-to-id
   table, which is why `furrow add --batch` exists. The board's own source
   file in that format is the next measurement (see the results table).

## Using it

The store is repo-local, so discovery needs no configuration:

```sh
cd furrow-usage-example
furrow sync --pull-only && furrow brief
```

`--pull-only` never pushes, so it also works in a clone that cannot push.
To publish a change to the board, run a plain `furrow sync`.

`furrow lint` is this board's rulebook; [CLAUDE.md](CLAUDE.md) holds the
rules lint cannot express, one line each. Every command's contract is
`furrow <cmd> --help`.

## Where findings go

A gap in furrow found while driving this board is filed on the private
`akira-toriyama/projects` board as a task whose repo is
`akira-toriyama/furrow`. Such a gap is never filed as a task here: this
board carries only the restaurant, so that a session reading it sees one
project, not two.

## Files that are not part of the example

`.github/`, `docs/commit-convention.md` and `glyph.toml` are not part of
the example. The `akira-toriyama` account distributes the first two to
every repository it owns, and `glyph.toml` configures the commit lint that
a workflow under `.github/` runs. Adopting furrow needs none of them:
`furrow init` writes the `.furrow/` directory and nothing outside it. One
of the workflows, `.github/workflows/task-lane.yml`, calls furrow's
reusable workflow, and the board it updates is `akira-toriyama/projects`,
never this one.
