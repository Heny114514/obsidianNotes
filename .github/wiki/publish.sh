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
git add tree.json search.json backlinks.json graph.json recent.json
if git diff --cached --quiet && [[ -f versions/9.json ]]; then
  echo 'No indexed changes'
  exit 0
fi
git commit --allow-empty -m "Index $source_sha"
ruby -rjson -rtime - "$source_sha" "$(git rev-parse HEAD)" <<'RUBY'
previous = File.exist?('version.json') ? JSON.parse(File.read('version.json')) : {}
count = JSON.parse(File.read('tree.json')).count { |entry| entry['type'] == 'note' }
manifest = {schema: 1, sourceSha: ARGV[0], indexSha: ARGV[1],
            revision: previous.fetch('revision', 0) + 1,
            updatedAt: Time.now.utc.iso8601, noteCount: count}
File.write('version.json', JSON.generate(manifest) + "\n")
RUBY
# Raw can ignore query strings. Rotate paths beyond its five-minute cache TTL.
mkdir -p versions
for slot in {0..9}; do
  cp version.json "versions/$slot.json"
done
git add version.json versions/{0..9}.json
git commit -m 'Publish Wiki manifest'
git push origin HEAD:refs/heads/wiki-index
