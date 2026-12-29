#!/usr/bin/env bash
# Runs every case on GitHub and checks that each one passes, or fails at the
# step it should. Needs GH_TOKEN, REF (branch to test) and RUN (a unique id).
set -euo pipefail

unit="Run unit tests"; db="Run database tests"; e2e="Run end-to-end tests"; ran="Check that tests ran"

# name | workflow | tests | allowed skips | step that should fail (empty: passes)
cases=(
  "quality passes|quality|tests/unit||"
  "quality failing test|quality|cases/failing.test.ts||$unit"
  "quality skipped test|quality|cases/skipped.test.ts||$ran"
  "quality allowed skip|quality|cases/skipped.test.ts|is skipped|"
  "quality no tests|quality|cases/missing||$unit"
  "quality no tests allowed|quality|cases/missing --passWithNoTests||$ran"
  "database passes|database|tests/database||"
  "database failing test|database|cases/failing.test.ts||$db"
  "database skipped test|database|cases/skipped.test.ts||$ran"
  "database no tests|database|cases/missing||$db"
  "e2e passes|e2e|tests/e2e||"
  "e2e failing test|e2e|cases/failing.spec.ts||$e2e"
  "e2e skipped test|e2e|cases/skipped.spec.ts||$ran"
  "e2e allowed skip|e2e|cases/skipped.spec.ts|is skipped|"
  "e2e no tests|e2e|cases/missing||$e2e"
)

for c in "${cases[@]}"; do
  IFS='|' read -r name suite tests allowed _ <<< "$c"
  gh workflow run case.yml --ref "$REF" -f id="$name ($RUN)" -f suite="$suite" \
    -f tests="$tests" -f allowed-skips="$allowed" > /dev/null
done
echo "Started ${#cases[@]} cases"

for _ in $(seq 1 100); do
  runs=$(gh run list --workflow case.yml --limit 100 --json databaseId,displayTitle,status,url)
  mine=$(jq --arg run "($RUN)" '[.[] | select(.displayTitle | endswith($run))]' <<< "$runs")
  [ "$(jq '[.[] | select(.status == "completed")] | length' <<< "$mine")" = "${#cases[@]}" ] && break
  sleep 15
done

wrong=0
for c in "${cases[@]}"; do
  IFS='|' read -r name _ _ _ want <<< "$c"
  id=$(jq -r --arg t "$name ($RUN)" '.[] | select(.displayTitle == $t) | .databaseId' <<< "$mine")
  got="did not start"
  if [ -n "$id" ]; then
    # The first failed step, "passes", or the job's state if it never finished
    got=$(gh run view "$id" --json conclusion,jobs --jq '
      if .conclusion == "success" then "passes"
      else ([.jobs[].steps[]? | select(.conclusion == "failure") | .name][0] // "ended as \(.conclusion)") end')
  fi
  if [ "$got" = "${want:-passes}" ]; then mark="ok   "; else mark="WRONG"; wrong=$((wrong + 1)); fi
  echo "$mark $name: ${want:+should fail at }${want:-should pass}; got: $got"
done

[ "$wrong" = 0 ] || { echo "::error::$wrong cases gave the wrong result"; exit 1; }
