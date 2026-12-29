#!/bin/bash
# Draft for milestone 4 (see SPEC.md). Used by hand on one project; not tested here.
# usage: REPO=owner/name SITE=https://example.com/login merge-queue.sh PR...
# Updates each pull request, waits for its checks, merges the tested commit and
# confirms production. Set MERGE_UPDATE=1 to merge main in instead of rebasing.
R=${REPO:?}; SITE=${SITE:?}; U=https://github.com/$R
head_of(){ git ls-remote $U refs/pull/$1/head | cut -f1; }
main_of(){ git ls-remote $U refs/heads/main | cut -f1; }
hex(){ [[ $1 =~ ^[0-9a-f]{40}$ ]]; }
checks(){ gh api "repos/$R/commits/$1/check-runs?per_page=100" -q '.check_runs[]|select(.app.id==15368)|select(.name=="quality" or .name=="database" or .name=="test")|[.name,.status,.conclusion]|@tsv' 2>/dev/null | grep -E '^(quality|database|test)'; }
for p in "$@"; do
 echo "=== #$p $(date -u +%T)"; result=timeout; asked=
 for i in $(seq 1 160); do
  H=$(head_of $p); M=$(main_of); hex "$H" && hex "$M" || { sleep 10; continue; }
  B=$(gh api repos/$R/compare/$M...$H -q .behind_by 2>/dev/null | head -1)
  [[ $B =~ ^[0-9]+$ ]] || { sleep 10; continue; }
  if [ "$B" != 0 ]; then
   if [ "$asked" != "$H$M" ]; then
    if [ -n "$MERGE_UPDATE" ]; then gh pr update-branch $p -R $R 2>&1 | grep -v -i hint | head -2; else gh pr update-branch $p -R $R --rebase 2>&1 | grep -v -i hint | head -2; fi
    asked="$H$M"; fi
   sleep 20; continue
  fi
  C=$(checks $H)
  if echo "$C" | grep -qE 'completed.(failure|cancelled|timed_out)'; then result=failed; break; fi
  if [ $(echo "$C" | grep -c 'completed.success') = 3 ]; then result=passed; break; fi
  sleep 20
 done
 echo "$result at ${H:0:7}"; echo "$C"
 [ $result = passed ] || continue
 for t in 1 2 3; do
  gh api -X PUT repos/$R/pulls/$p/merge -f sha=$H -f merge_method=merge 2>&1 | head -2
  X=$(gh api repos/$R/pulls/$p -q .merged 2>/dev/null | head -1); [ "$X" = true ] && break; sleep 10
 done
 [ "$X" = true ] || { echo "NOT MERGED"; exit 1; }
 M=$(gh api repos/$R/pulls/$p -q .merge_commit_sha 2>/dev/null | head -1); D=
 for i in $(seq 1 60); do D=$(gh api repos/$R/commits/$M/status -q '.statuses[]|select(.context=="Vercel")|.state' 2>/dev/null | head -1); [ "$D" = success ] || [ "$D" = failure ] || [ "$D" = error ] && break; sleep 15; done
 W=$(curl -s -o /dev/null -w '%{http_code}' "$SITE")
 echo "merged ${M:0:7} deploy=$D login=$W"
 [ "$D" = success ] && [ "$W" = 200 ] || { echo "STOP: production needs a look"; exit 1; }
done
