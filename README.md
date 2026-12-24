# git-commit-cron-jobs

A tiny, self-contained automation that creates a batch of commits in **this
repository, and only this repository, once per day** using GitHub Actions.

It exists to keep a steady, dated development log (and a lit-up contribution
graph). It is deliberately isolated: it never clones, edits, or pushes to any
of your other repositories.

## How it works

- `.github/workflows/daily-commits.yml` runs on a daily cron (`04:00 UTC`,
  which is `09:00` Pakistan time) in GitHub's cloud. Your own computer does
  **not** need to be on.
- Each run calls `scripts/make-commits.sh`, which appends 20–30 dated lines to
  `activity-log.md`, making one commit per line, then pushes them.
- Each line pulls a short engineering note from `scripts/notes.txt`, so the
  history has at least a little real content rather than empty churn.

## Why commits count on your graph

GitHub counts a commit toward your contribution graph when its **author email**
is tied to your account and it lands on the repo's default branch. The workflow
sets the author email to your GitHub `noreply` address
(`141754266+ahmadrashad1@users.noreply.github.com`), so commits count without
putting a personal email in a public repo.

## Running it

- **Automatically:** nothing to do — it fires daily.
- **Manually:** GitHub → this repo → **Actions** → **daily-commits** →
  **Run workflow**.

## Tuning

Edit the `env:` block in `.github/workflows/daily-commits.yml`:

| Variable      | Meaning                        | Default |
| ------------- | ------------------------------ | ------- |
| `MIN_COMMITS` | fewest commits per run         | `20`    |
| `MAX_COMMITS` | most commits per run           | `30`    |

Change the `cron:` line to adjust the time (it is in UTC).

## Turning it off

Comment out or delete the `schedule:` block in the workflow, or disable the
workflow from the Actions tab.
