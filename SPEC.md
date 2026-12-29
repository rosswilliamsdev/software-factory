# Software factory: spec

Status: agreed 2026-12-29. Milestone 1 is in progress.

## Problem

Making one project safe for agents to work on took days: checks that can't pass by accident, a protected `main`, Dependabot updates that can pass, and merges confirmed in production. All of it lives in that one repository. Other projects would need the same work again, and copies would drift apart.

## Goal

One repository that any supported project installs from. A project that uses it has these guarantees:

1. A change can't reach `main` unless the required checks pass.
2. A passing check means the tests ran, not that they were skipped.
3. After a merge, someone or something confirms that production deployed.
4. An improvement made in the factory reaches each project as a pull request, tested by that project's own checks.

## Non-goals

- Stacks other than Next.js, npm and Vercel, with or without Prisma and PostgreSQL. Others wait until two projects work well.
- Writing features without a person deciding what to build.
- Hosting, monitoring or a web interface.
- A shared `CLAUDE.md`. Domain rules stay in each project.

## What it contains

```
software-factory/
├── .claude-plugin/          plugin and marketplace manifests
├── skills/
│   ├── setup/               install or update the factory in a project
│   ├── merge-queue/         merge several pull requests safely
│   └── doctor/              report what is missing, without changing anything
├── .github/workflows/       shared workflows, plus the factory's own tests
├── templates/               issue form, Dependabot settings, caller workflows
└── scripts/                 branch protection, merge queue
```

Scripts do the work and skills decide when to run them. That keeps the steps that matter the same every time, and testable without an agent.

## Shared workflows

Each project keeps a short workflow that calls the shared one at an exact version:

```yaml
jobs:
  quality:
    uses: rosswilliamsdev/software-factory/.github/workflows/quality.yml@v1.0.0
    with:
      node-version: 22
```

| Workflow | Runs | Required check |
| --- | --- | --- |
| `quality` | Type check, lint, unit tests, build | Yes |
| `database` | Migrations and database tests on a temporary PostgreSQL | If the project has database tests |
| `e2e` | Playwright on a seeded temporary database | If the project has browser tests |
| `audit` | `npm audit`, daily and when dependencies change | Never: a new advisory would block unrelated work |

Requirements:

- No workflow needs repository secrets, because GitHub withholds them from Dependabot.
- Test jobs fail if no test ran or any test was skipped, unless the project lists the allowed skips.
- The Node version matches production.
- A missing test type is reported by `doctor`. It never appears as a passing check.

## Skills

### `doctor`

Read-only. Reports each item as present, missing or wrong:

- workflows, factory version and required checks
- branch protection, including whether it applies to admins
- Node version in CI compared with production
- repository secrets that no workflow reads
- **whether the local `.env` uses the production database**, reported without printing any credentials
- whether deployments run migrations over a direct database connection

### `setup`

1. Runs `doctor` and shows the plan.
2. Adds the missing files on a branch and opens a pull request. It never overwrites a changed file without showing the difference.
3. After that is merged and `main` is green, asks before turning on branch protection.
4. Opens a pull request with a failing test, confirms GitHub refuses to merge it, then closes it and deletes the branch.

Running it again on a finished project changes nothing.

### `merge-queue`

Takes a list of pull requests and handles them one at a time:

1. Update from `main` and wait for the required checks.
2. Merge only the exact commit that was tested.
3. Wait for the production deployment and check that the site responds.
4. **Stop if the deployment fails.** If only a pull request's checks fail, leave it open and continue.

It must also:

- show any database migration before merging it, and ask if it changes existing data
- notice when something else is merging into `main`, and wait instead of competing with it
- end with a report of what is merged, what is live and what is still open

## Branch protection

Required checks from GitHub Actions only, branch up to date, pull request required with 0 approvals, applies to admins, no force pushes or deletion.

## Limits to know about

- **The factory must be public.** GitHub doesn't let a public repository call workflows from a private one, and the first projects are public. It must never contain project details or credentials.
- **Private projects need a paid GitHub plan** for branch protection. `doctor` should say so instead of failing.
- **Check names change.** A shared workflow reports as `quality / quality`, not `quality`. Branch protection must switch to the new names in the same step, or every pull request waits forever.
- **GitHub's own merge queue isn't available** for repositories owned by a personal account, so the factory needs its own.

## Milestones

| | Work | Done when |
| --- | --- | --- |
| 1 | Shared workflows, tagged `v1.0.0`, tested against a small sample app in this repository | A sample with a failing, skipped or missing test fails |
| 2 | Move the first project to them | The same tests run as before, and a failing pull request still can't be merged |
| 3 | `doctor` and `setup` | A second project that starts with no tests or workflows is protected by running `setup` |
| 4 | `merge-queue` | It merges three pull requests, and stops when a deployment fails on purpose |
| 5 | Release `v1.1.0` | Both projects receive it as a Dependabot pull request |

Milestone 3 is the real test. Anything the second project needs that the first didn't shows which parts were never general.

## Decisions

Agreed with the owner on 2026-12-29:

1. **Home:** a new public repository, `software-factory`, separate from `skills`. That one holds career and design prompts, and mixing them would tie its changes to every project's checks.
2. **Versions:** projects pin an exact version. A moving tag would update every project at once without a pull request, so one mistake would break them all.
3. **Projects with no tests:** `setup` adds one real test and requires only `quality`. Requiring more would block a new project on day one.
4. **Merging:** agents merge only the pull requests the owner names. Merging deploys to production and can change its database.
