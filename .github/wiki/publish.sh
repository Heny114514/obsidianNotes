#!/usr/bin/env bash
set -euo pipefail
source_sha=$(git rev-parse HEAD)
root=$(pwd)
out=$(mktemp -d)
trap 'git -C "$root" worktree remove --force "$out" 2>/dev/null || true' EXIT
if git ls-remote --exit-code origin refs/heads/wiki-index >/dev/null; then
  git fetch --depth=1 origin refs/heads/wiki-index
  git worktree add --detach "$out" FETCH_HEAD
else
  status=$?
  if [[ $status != 2 ]]; then exit "$status"; fi
  git worktree add --detach "$out" HEAD
  git -C "$out" switch --orphan wiki-index
fi
ruby .github/wiki/build.rb "$out"
cd "$out"
export GIT_AUTHOR_NAME='github-actions[bot]' GIT_AUTHOR_EMAIL='41898282+github-actions[bot]@users.noreply.github.com'
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
git add tree.json search.json backlinks.json graph.json
if git diff --cached --quiet; then
  echo 'No indexed changes'
  exit 0
fi
git commit -m "Index $source_sha"
printf '{"schema":1,"sourceSha":"%s","indexSha":"%s"}\n' "$source_sha" "$(git rev-parse HEAD)" > version.json
git add version.json
git commit -m 'Publish Wiki manifest'
git push origin HEAD:refs/heads/wiki-index
