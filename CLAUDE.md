# Software factory

Shared GitHub checks, and later Claude Code skills, that any supported project can install. Read [SPEC.md](SPEC.md) first: it holds the goal, the milestones and the decisions already made. [README.md](README.md) explains how projects use it.

## Working agreement

- A request to build, fix or change something is permission to edit files. For questions and reviews, report back without editing.
- Commit, push, merge or release only when the owner asks. Each is a separate action.
- Work on a branch, not `main`, and use conventional commit messages.
- This repository is public. Never add credentials or details of the projects that use it.

## How it works

- `quality`, `database`, `e2e` and `audit` in `.github/workflows/` are the product. Changing their inputs or job names breaks the projects that call them, so it needs a new major version.
- Shared workflows can't read other files from this repository when a project calls them. That's why the "Check that tests ran" step is repeated in three of them. Keep the copies the same.
- `self-test.yml` starts every case in `scripts/self-test.sh` through `case.yml`. Red "Case" runs are normal. Only the Self-test result counts.
- When a workflow accepts or refuses something new, add a case that proves it.

## Lessons from the first project

- Vitest exits successfully when every test is skipped, so check the number that ran.
- GitHub withholds repository secrets from Dependabot. A check that needs one always fails there.
- A deployment can fail after a merge even though every check passed. Prisma's migration lock timed out twice in a row, and a redeploy worked once the lock was free. The cause wasn't found.
- Another session may be merging at the same time. Each merge makes every other pull request out of date.
- When asking GitHub's API to merge, send the full commit ID. A malformed request is also refused, which can look like branch protection working.
- `gh` can print `hint:` lines along with its output, so take only the first line of a value.

## Next

1. Release `v1.0.0` once the Self-test passes on `main`.
2. Milestone 2: move the first project to these workflows. Its branch protection must switch to the new check names in the same step.
3. Milestone 4 has a starting point in `scripts/merge-queue.draft.sh`.
