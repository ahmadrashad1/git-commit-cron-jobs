#!/usr/bin/env bash
#
# make-commits.sh — append dated entries to the activity log and create one
# git commit per entry. Produces a randomized number of commits (default 20-30).
#
# This script ONLY ever touches files inside THIS repository. It never clones,
# modifies, or pushes to any other repository.
#
# Environment overrides (all optional):
#   MIN_COMMITS   minimum commits to create (default 20)
#   MAX_COMMITS   maximum commits to create (default 30)
#   LOG_FILE      file to append to        (default activity-log.md)
#   GIT_NAME      commit author name        (default current git config)
#   GIT_EMAIL     commit author email       (default current git config)
#
set -euo pipefail

MIN_COMMITS="${MIN_COMMITS:-20}"
MAX_COMMITS="${MAX_COMMITS:-30}"
LOG_FILE="${LOG_FILE:-activity-log.md}"
QUOTES_FILE="scripts/notes.txt"

# Move to the repo root (directory that contains this script's parent).
cd "$(git rev-parse --show-toplevel)"

# Identity: use env overrides if provided (the workflow sets these).
if [[ -n "${GIT_NAME:-}" ]]; then git config user.name  "$GIT_NAME";  fi
if [[ -n "${GIT_EMAIL:-}" ]]; then git config user.email "$GIT_EMAIL"; fi

# Once-per-day guard: if the log already has entries dated today (UTC), a run
# has already happened today, so do nothing. This makes the workflow safe to
# trigger multiple times a day (fallback schedules, manual runs) without ever
# producing two batches in one day.
TODAY="$(date -u +%F)"
if [[ -f "$LOG_FILE" ]] && grep -q "^- ${TODAY}T" "$LOG_FILE"; then
  echo "Entries for ${TODAY} already exist in ${LOG_FILE}; nothing to do."
  exit 0
fi

# Pick a randomized commit count in [MIN, MAX].
span=$(( MAX_COMMITS - MIN_COMMITS + 1 ))
if (( span < 1 )); then span=1; fi
COMMITS=$(( MIN_COMMITS + RANDOM % span ))

echo "Creating $COMMITS commits into $LOG_FILE ..."

# Ensure the log file exists with a header.
if [[ ! -f "$LOG_FILE" ]]; then
  {
    echo "# Activity Log"
    echo ""
    echo "Automated daily development activity. Each line is one commit."
    echo ""
  } > "$LOG_FILE"
fi

# Load notes (one per line) for a little real content per commit.
mapfile -t NOTES < "$QUOTES_FILE" 2>/dev/null || NOTES=("activity checkpoint")
num_notes=${#NOTES[@]}
if (( num_notes == 0 )); then NOTES=("activity checkpoint"); num_notes=1; fi

# Spread the commit timestamps across today so history looks like activity
# throughout the day rather than one burst.
start_of_day=$(date -u -d "today 00:00:00" +%s)

for (( i = 1; i <= COMMITS; i++ )); do
  # Even spacing across the 24h day, with a small random jitter.
  frac_num=$(( i * 86400 ))
  offset=$(( frac_num / (COMMITS + 1) ))
  jitter=$(( RANDOM % 600 ))                      # up to 10 min
  ts_epoch=$(( start_of_day + offset + jitter ))
  ts_iso=$(date -u -d "@${ts_epoch}" +'%Y-%m-%dT%H:%M:%SZ')

  note="${NOTES[$(( RANDOM % num_notes ))]}"

  printf -- '- %s — %s\n' "$ts_iso" "$note" >> "$LOG_FILE"

  git add "$LOG_FILE"

  export GIT_AUTHOR_DATE="$ts_iso"
  export GIT_COMMITTER_DATE="$ts_iso"

  git commit -q -m "chore(log): activity entry ${i}/${COMMITS} ($(date -u -d "@${ts_epoch}" +'%Y-%m-%d'))"
done

echo "Done. Created $COMMITS commits."
