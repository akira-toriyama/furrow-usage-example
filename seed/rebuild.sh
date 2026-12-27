#!/bin/sh
# seed/rebuild.sh — regenerate the live board from seed/. Every id changes, so a
# drill run on the result is a new baseline (docs/drills.md). Epics come from
# epics.ndjson (add, then deps by title, then the lane), tasks from
# tasks.ndjson in one `add --batch`. config.toml and meta.json are kept; the
# staged deletions and the new shards ride `furrow sync` together.
set -eu
cd "$(dirname "$0")/.."
# Every write must reach the store this script empties. An inherited FURROW_DIR
# would send the new epics to another board.
export FURROW_DIR="$PWD/.furrow"
# Ask before the deletion: a furrow on another schema refuses the first
# `epic add`, and by then the store is empty.
board=$(furrow board --json)
# `writable` alone lets a furrow v11 through on a board still at schema 13, and
# v11 has no `epic move`.
if [ "$(printf '%s' "$board" | jq -r '.binary_schema_version >= 14')" != true ]; then
  echo "seed/rebuild.sh: needs furrow v12 or newer, but this is $(furrow --version). Nothing was deleted." >&2
  exit 1
fi
if [ "$(printf '%s' "$board" | jq -r .writable)" != true ]; then
  state=$(printf '%s' "$board" | jq -r .schema_state)
  echo "seed/rebuild.sh: furrow cannot write this board (schema_state: $state). Nothing was deleted." >&2
  if [ "$state" = outdated ]; then
    # The sync commits the upgraded shards; `git rm` below refuses modified ones.
    echo "Run \`furrow upgrade --yes\` and \`furrow sync\`, then this script again." >&2
  else
    echo "Run \`furrow doctor\` to see why." >&2
  fi
  exit 1
fi
# furrow also refuses a `meta` key that config.toml does not define, or that it
# defines with another type.
unknown=$(cat seed/epics.ndjson seed/tasks.ndjson | jq -rn --argjson board "$board" '
  [inputs | .meta // {} | to_entries[]
   | {key, type: (.value | type)}
   | select($board.meta_keys[.key].type != .type)]
  | unique[] | "  furrow config set meta.\(.key).type \(.type)"')
if [ -n "$unknown" ]; then
  echo "seed/rebuild.sh: .furrow/config.toml does not define every meta key of the seed with its type. Nothing was deleted." >&2
  echo "Run these lines, then this script again:" >&2
  echo "$unknown" >&2
  exit 1
fi
git rm -rq .furrow/tasks .furrow/bodies .furrow/epics
# A stop from here on leaves the store half built. The new shards are not in git,
# so the way back also cleans them out: a second epic with the same title would
# stop the next run.
trap '[ $? -eq 0 ] || echo "seed/rebuild.sh: stopped after the deletion. To put the board back:
  git checkout HEAD -- .furrow/tasks .furrow/bodies .furrow/epics
  git clean -fdq .furrow/tasks .furrow/bodies .furrow/epics" >&2' EXIT
mkdir -p .furrow/tasks .furrow/bodies .furrow/epics
# Each `epic add` notes on stderr that a list narrowed to a repo leaves the epic
# out until it has a task. The batch below files the tasks.
jq -c . seed/epics.ndjson | while IFS= read -r line; do
  title=$(printf '%s' "$line" | jq -r .title)
  goal=$(printf '%s' "$line" | jq -r '.goal // empty')
  labels=$(printf '%s' "$line" | jq -r '.labels | join(",")')
  set -- furrow epic add "$title" --goal "$goal" -l "$labels"   # the board scope supplies the repo
  for kv in $(printf '%s' "$line" | jq -r '.meta | to_entries[] | "\(.key)=\(.value)"'); do
    set -- "$@" --meta "$kv"
  done
  # The epic's day must exist before the task batch: a task line's `follows`
  # is refused unless the epic it names already carries one.
  anchor=$(printf '%s' "$line" | jq -r '.anchor // empty')
  if [ -n "$anchor" ]; then set -- "$@" --anchor "$anchor"; fi
  "$@" >/dev/null
done
jq -c . seed/epics.ndjson | while IFS= read -r line; do
  title=$(printf '%s' "$line" | jq -r .title)
  printf '%s' "$line" | jq -r '.deps[]' | while IFS= read -r dep; do
    furrow epic set "$title" --add-dep "$dep" >/dev/null
  done
  # `epic add` cannot open an epic, so each one takes its lane here.
  furrow epic move "$title" "$(printf '%s' "$line" | jq -r .lane)" >/dev/null
done
furrow add --batch seed/tasks.ndjson --json >/dev/null
furrow lint   # the story's passed dates are warnings; an error stops here, before the sync
echo "rebuilt: $(furrow ls --all -n 0 --json | jq length) tasks — now: furrow sync"
