#!/bin/sh
# test2-mutation.sh [--strict] [options of test2-mutation] files
#
# Run by prek or pre-commit, see docs/pre-commit.md
set -e

strict=no
if [ "$1" = --strict ]; then
    strict=yes
    shift
fi

if ! command -v test2-mutation > /dev/null; then
    echo "This hook needs test2-mutation: cpanm Test2::Mutation"
    exit 1
fi

if [ -n "$PRE_COMMIT_FROM_REF" ] && [ -n "$PRE_COMMIT_TO_REF" ]; then
    head=$(git rev-parse HEAD)
    to=$(git rev-parse "$PRE_COMMIT_TO_REF")
    if [ "$head" != "$to" ]; then
        echo "test2-mutation: the commit being pushed is not checked out. Skipping."
        exit 0
    fi
    range=$PRE_COMMIT_FROM_REF...$PRE_COMMIT_TO_REF
elif [ -n "$PRE_COMMIT_REMOTE_NAME" ]; then
    echo "test2-mutation: nothing to compare with on the first push. Skipping."
    exit 0
else
    range=--cached
fi

diff=$(mktemp)
trap 'rm -f "$diff"' EXIT
git diff --no-color --no-ext-diff --no-textconv --src-prefix=a/ --dst-prefix=b/ --diff-filter=d "$range" -- '*.pm' > "$diff"

# In a worktree, git tells a hook where the repository is. A test that makes a repository of its own would change this one.
# shellcheck disable=SC2046
unset $(git rev-parse --local-env-vars)

status=0
output=$(test2-mutation --in-diff - "$@" < "$diff") || status=$?
printf '%s\n' "$output"

# Perl can also exit with 1 before it prints a summary.
if [ "$status" = 1 ] && [ "$strict" = no ] &&
    printf '%s\n' "$output" | tail -n 1 | grep -Eq '^[0-9]+ mutants[.:]'; then
    exit 0
fi
exit "$status"
