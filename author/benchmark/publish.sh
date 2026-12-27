#!/bin/sh
# publish.sh result.json: adds a result to the branch "benchmark", and writes its page and the image in the README again
set -eu
result=$PWD/$1
here=$(cd "$(dirname "$0")" && pwd)
branch=benchmark
pages=$(mktemp -d)/pages

# 2 when there is no such branch yet, and something else when it cannot tell
status=0
git ls-remote --exit-code --heads origin "refs/heads/$branch" || status=$?
case $status in
    0) git fetch --depth 1 origin "$branch" && git worktree add --detach "$pages" FETCH_HEAD ;;
    2) git worktree add --orphan -b "new-$branch" "$pages" ;;
    *) exit "$status" ;;
esac

cat "$result" >> "$pages/results.jsonl"
perl "$here/page.pl" "$pages/results.jsonl" > "$pages/README.md"
perl "$here/chart.pl" "$pages/results.jsonl" > "$pages/speed.svg"
cd "$pages"
git add README.md results.jsonl speed.svg
git -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
    commit --quiet --message "Add the results of $(git -C "$here" rev-parse --short HEAD)"
git push origin "HEAD:refs/heads/$branch"
