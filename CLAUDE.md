# CLAUDE.md

This board is a worked example for Claude Code: a one-day restaurant, five
epics, a hundred tasks, a dependency graph. `furrow lint` is the rulebook (it
exits 1 whenever it reports an error: never chain a read behind it with `&&`);
the lines below are the rules lint cannot express (docs/drills.md measures
which ones a fresh session actually needs), grouped by the situation a
session is in. Every command's contract is `furrow <cmd> --help`.

## The pick

- Pick in this order: a `ready` task overdue (lint's `due-overdue`), then a
  `ready` task due today (`due-today`) or a `ready` repeating one whose
  `start` is today (`start-passed`), then the task already in `in-progress`,
  then `next`'s first row. An operator's request outranks this order.
- `priority` is lower-is-sooner, and inside one tier it is the tie-break —
  not how long a task has been overdue.
- A repeating task carries a `start`, the day it is done, and no `due`. One
  whose `start` was on an earlier day (`start-passed` too) is a lapsed
  occurrence, not today's work: it runs on its next scheduled day, its start
  is not pushed to clear the lint, and a reschedule moves that one's `UNTIL`
  alone — its start stays where it lapsed. This covers the LAPSED occurrence
  only; for a repeat that has not lapsed see "The event date moves".
- The due and start-passed bands span every epic, so the pick is taken
  wherever it sits — never `epic move <epic> active` to reach it — and an
  epic's `deps` order the epics, not their tasks: a task with no unmet dep is
  workable whatever its epic waits on.
- A `waiting` row is never the pick (its `start` is a chase date, below).

## One task in flight

- One task in flight per session. The rule counts work you START
  (`set --lane in-progress`), not inbound facts you file: closing a
  `waiting` task on an arrival, retiring a 前提, rewording a row start
  nothing.
- A pick you will close in the same session still starts: it goes through
  `in-progress` and bumps the task in flight.
- Starting a task while another is `in-progress` moves that one back to
  `ready` with a `furrow note` saying where it stopped — the note first,
  then `set --lane ready`; it is never left open beside the new one, and it
  is resumed — its lane restored, no work implied — once the new one
  closes.
- A session owes only its pick: `due-overdue` and `start-passed` on tasks it
  did not take (a `waiting` chase, a lapsed repeat) stay, are named in the
  closing read, and are never snoozed to clear them (a reschedule that moves
  every derived date is not a snooze).

## Deps, handoffs, promotion

- Deps are the truth; bodies describe. When a body's 前提 contradicts a dep
  edge, fix the edge with `furrow set --add-dep` / `--rm-dep`, never the
  prose.
- A handoff is a task named in 完了条件 — the receiver of this task's
  output, or the input it consumes — and it has an edge; a `[[link]]`
  anywhere else (前提, 次の一手, メモ) is context and needs none.
- A close that satisfies a dependent's last dep promotes that dependent to
  `ready`: the session does it (`furrow set <id> --lane ready` — furrow
  never moves a lane on its own), `show`'s `blocks` names it, and the close
  note says so.

## The body, its rows, the close

- Bodies keep the template 目的 / 完了条件 / 前提 / 次の一手; the close
  appends 結果 last (`done --note`).
- Progress is appended with `furrow note`; `edit --body` replaces the whole
  file and is for repair only (a derived date that moved).
- Rows are ticked with `check <i>` as their work lands; a close settles the
  完了条件, not the checklist, so a row whose condition never arose stays
  unticked and the close note says so.
- A ticked row is history: reword only an unticked row, and add a row for
  the next occurrence instead of rewording a ticked one.
- A 前提, 現状 or 完了条件 line that stopped being true is retired with
  `furrow note`, saying what changed; the line itself stays. A stale 前提
  under a 完了条件 that still holds needs only that note; a stale 完了条件
  needs a redo task (below).

## A done task

- A done task's body is history: never rewrite it, never append to it, and
  its title, dates and 結果 stay as written; its labels and refs are not
  history (a drop takes `cand-x` off a done task too).
- Redo work is a new task with a dep on the one it replaces: it inherits
  that task's epic, labels and body template, its date is the replaced task's
  D-N re-derived — or today, when that date is already past — and one redo
  covers every recipient of the thing it redoes (one re-inquiry to A, B and
  C, not three).

## `waiting`, and a reply that arrives

- `waiting` is a terminal lane: its task stays off `next` until you move
  it. Its `start` is the chase date: `start-passed` there means "chase or
  escalate", not "begin it". Its `due` is the day the wait has to be over:
  `due-overdue` there means "take the way out its 次の一手 names", not "do
  it".
- A close may come straight from `waiting`; `in-progress` is only for work
  you are doing.
- `dep-parked` naming a dep in `waiting` reports a reply that has not
  arrived, not a defect: the dep closes from `waiting` when the reply lands,
  so run neither command the finding offers (`furrow move` to an open lane,
  `furrow set --rm-dep`).
- Before filing an answer, read the decision task's 前提: the knockout
  conditions live there and nowhere else.
- A reply that answers part of what was asked closes the task that asked
  for the answered part; every task still waiting for the rest gets a note
  naming the missing sections and keeps its rows and its lane — nothing
  unanswered is inferred as answered. That holds for candidates still in
  the running: a dropped candidate's unanswered sections are not chased,
  and its rows go with the drop.

## A candidate drops out

- A venue candidate is a label, not a task: `cand-a` / `cand-b` / `cand-c`
  marks the tasks whose plan is rewritten if that candidate drops out, so a
  withdrawal — and a reply, which touches the same tasks — is
  `furrow ls --all -l cand-b` (every lane, done included). `cand-x` also
  marks a task whose clause counts the surviving candidates (the C chase
  task carries all three). A task that merely names a candidate carries no
  label; the comparison table itself is `notes/venue-compare.md`.
- A candidate that fails a knockout condition (the decision task's 前提)
  drops the moment the failing answer lands, and so does one that withdraws
  for its own reasons; the session filing the answer executes the drop, and
  the decision task alone records why among tasks (the epic's body records
  nothing; the other rewrites cite the drop, not the reason) — under
  `notes/` the 運用 line says where the reason goes.
- The 「候補が 2 件残る場合に限る」 clause on a chase task guards its timeout
  — dropping a candidate that never answered — never a knockout or a
  withdrawal: those drop the candidate whatever the count, and at one
  survivor the decision task records only whether that one is acceptable.
- A drop — whatever the operator calls it: 落とす, 処分, dispose — rewrites
  every `ls --all -l cand-x` task in place — retitle, reword, note; never
  remove, `icebox` or `bin` — and takes `cand-x` off each task as that task's
  last write (before `done` on a task the drop closes), so `ls --all -l cand-x`
  coming back empty is the check that the drop is complete.
- The task keeps its scope unless the population its title counts has
  changed (候補 3 件 → 2 件): then `furrow set --title` plus the same note —
  at one member the count goes and the name stays (候補 A) — the rows for the
  dropped member go with `check --rm` (highest index first: indexes shift),
  and a row that counts the population (3 件分, 両会場分) is
  `check --reword`ed to the survivors, never removed.
- That count is the population this task works (返信済み A/B 2 会場 counts
  the venues whose inventory it fills): it shrinks when a member drops out
  and never grows because a fact arrived, and a task with no candidate
  label whose 前提 names the candidate gets the 前提 retired, nothing more.
- If the survivors' work is already finished — read the table under
  `notes/` the task fills, not the body's 現状 alone — close the task in the
  same pass.
- A dropped candidate is not a 落選: the decline row counts the survivors
  only.
- A candidate is a label, never an edge: a drop removes no dependency —
  every edge on this board is a population edge that survives with the
  other candidates.
- `ls --all -l cand-x` is the rewrite set; the tasks whose 前提 merely
  names the candidate are found with `grep -l` over `.furrow/bodies` (a
  one-letter name is not searchable) and get only that 前提 retired.
- A drop never moves a date: a chase date on a task it rewrites stays as it
  is, and a date that belonged only to the dropped member is named in the
  note.

## The event date moves

- The event date lives in ONE place: the venue epic's `anchor` field
  (`furrow epic show 会場 --json | jq -r .anchor` — `会場` is a unique title
  substring; ids change on every regeneration, titles do not).
- Every task whose `start` or `due` follows it carries `follows: <the venue
  epic>`, so the sets are selectors rather than prose: `-q follows:<epic>` is
  the derived set, `-q 'has:due no:follows'` the dates the other side or the
  calendar fixed — a venue's application or payment deadline, a booked
  appointment, a slot chosen because the day is a public holiday. Those carry
  no `follows` and a reschedule leaves them where they are (a task to confirm
  one with the other side, not a shift, is what moves it). A done task's
  dates are history (above) and stay.
- A repeating task carries no `follows` either — a series runs from
  `repeat_anchor` — so a reschedule moves each of `-q has:repeat` BY HAND:
  its `start` and its rule's `UNTIL` both shift by the same delta as the day,
  in one write (`furrow set <id> --start <date> --repeat '<rule>'`); a lapsed
  one takes `--repeat` alone ("The pick"). No lint code names a series left
  behind: `due-inversion` compares dues, and a series has none.
- The body still marks a fixed date with a line beginning `固定:` (the word
  alone is also a verb; only the line prefix is the marker). That line is
  now an EXPLANATION for the reader, not the mechanism — the absent
  `follows` is what the machine reads. When the shift pushes a derived due
  past a fixed one, the inversion stands, and `due-inversion` names it,
  until the confirmation lands.
- A date in 待ち先, 現状 or 結果 is a log of something that happened and
  never moves; a date in 次の一手, 前提 or 完了条件 is derived.
- A reschedule is `furrow epic set 会場 --anchor <the new day>`: it previews
  every follower's `start` and `due` old → new, applies on `--yes` in one
  write, and is a no-op on the same day again. It moves no prose, so the
  body lines and checklist rows that spell a derived date are still rewritten
  by hand (`edit --body`, `check --reword`), and a candidate dropped for a
  date-specific reason is re-checked (one that also fails a knockout stays
  out).

## `notes/`

- `notes/` is part of the board and lives: a task rewrite edits its note in
  the same change, and a done task's note keeps taking dated additions (its
  body does not) — a sent text or a log line inside one is appended to,
  never rewritten (a re-issued text is a new dated section of the same
  note), a status cell in one of its tables is updated in place, and a task
  title or a count it quotes from a done task stays as written (the dated
  line under it carries the new one).
- A note that copies a body's text follows the body: what the copy wants
  and the body lacks goes into the body (or its checklist) first.
- `notes/venue-compare.md`'s 運用 line (a dropped candidate's row and column
  stay, the reason goes into 基本情報's 状態 cell, a table without one gets a
  dated line) applies to every note that carries a candidate column.
- `notes/` you commit yourself; `furrow sync` publishes only what furrow
  wrote under `.furrow/`.
