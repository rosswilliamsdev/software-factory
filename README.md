# Software factory

Shared checks for Next.js projects on Vercel, with or without Prisma and PostgreSQL. A project calls these workflows instead of keeping its own copies.

They are strict about one thing: **a check passes only if its tests really ran.** A skipped test, or no tests at all, is a failure.

This is milestone 1 of [the spec](SPEC.md). The Claude Code skills that install it in a project come later.

## Use it in a project

```yaml
# .github/workflows/checks.yml
name: Checks

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

permissions:
  contents: read

jobs:
  quality:
    uses: rosswilliamsdev/software-factory/.github/workflows/quality.yml@v1.0.0
    with:
      unit-tests: tests/unit
      env: |
        DATABASE_URL=postgresql://dummy:dummy@localhost:5432/dummy

  database:
    uses: rosswilliamsdev/software-factory/.github/workflows/database.yml@v1.0.0
    with:
      database-tests: tests/database

  e2e:
    uses: rosswilliamsdev/software-factory/.github/workflows/e2e.yml@v1.0.0
    with:
      prepare: npm run seed
      generated-secrets: NEXTAUTH_SECRET
```

Use an exact version. Dependabot then offers each new version as a pull request, which has to pass the project's own checks.

In branch protection, the checks are named `quality / quality`, `database / database` and `e2e / e2e`.

## Workflows

| Workflow | What it does | The project needs |
| --- | --- | --- |
| `quality.yml` | Type check, lint, unit tests, build | Vitest and a `lint` script |
| `database.yml` | Applies migrations to an empty PostgreSQL, then runs the database tests | Vitest and Prisma migrations |
| `e2e.yml` | Playwright on a temporary database | Playwright, and a config that starts the app |
| `audit.yml` | `npm audit` | Nothing. Never make it a required check: a new advisory would block unrelated work |

Every project needs a `package-lock.json`. Each workflow file describes its inputs. Two to know about:

- `node-version` and `postgres-version` should match production.
- `allowed-skips` lists tests that may be skipped, by full name.

None of them uses repository secrets, because GitHub withholds those from Dependabot. Never put a real secret in `env`: it would be visible in the workflow file.

## Work on the factory

`sample/` is a small app that the workflows run on. `cases/` inside it holds tests that fail or are skipped on purpose.

The **Self-test** workflow starts 15 cases on GitHub and checks that each one passes, or fails at the right step. Individual "Case" runs are therefore often red. Only the Self-test result matters.

Add a case to `scripts/self-test.sh` when you change what a workflow accepts or refuses.

If `npm install` in `sample/` crashes with `edgesOut`, update the lockfile with `npx npm@11 install --package-lock-only`. npm 10 has a bug that Vitest triggers.
