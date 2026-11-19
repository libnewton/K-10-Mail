#!/usr/bin/env bash
# Moves the K10 fork onto a newer upstream K-9 Mail release.
#
# Usage: k10/update-upstream.sh [NEW_TAG]
#   NEW_TAG  upstream tag, e.g. K9MAIL_26_0. Default: newest stable K9MAIL_* tag.
#
# Run it from the current K10 branch with a clean working tree. It
#   1. fetches upstream tags from the "origin" remote,
#   2. creates branch k10-v<version> from NEW_TAG,
#   3. cherry-picks every commit between K10_UPSTREAM_TAG and your current
#      branch (= only your own changes: siderail + k10/ tooling),
#   4. updates K10_UPSTREAM_TAG in k10/k10.env and commits that.
# Only git runs on the host; building happens with k10/build.sh in Docker.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_DIR}"
# shellcheck source=k10.env
source "${SCRIPT_DIR}/k10.env"

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "Working tree has uncommitted changes. Commit or stash them first." >&2
  exit 1
fi

git fetch origin --tags

NEW_TAG="${1:-$(git tag -l 'K9MAIL_*' --sort=-v:refname | grep -E '^K9MAIL_[0-9]+(_[0-9]+)+$' | head -n 1)}"
OLD_TAG="${K10_UPSTREAM_TAG}"
OLD_BRANCH="$(git rev-parse --abbrev-ref HEAD)"

git rev-parse -q --verify "refs/tags/${NEW_TAG}" > /dev/null || { echo "Unknown tag ${NEW_TAG}" >&2; exit 1; }
if [ "${NEW_TAG}" = "${OLD_TAG}" ]; then
  echo "Already based on ${NEW_TAG}. Nothing to do."
  exit 0
fi

VERSION="$(echo "${NEW_TAG#K9MAIL_}" | tr '_' '.')"
NEW_BRANCH="k10-v${VERSION}"

echo "Old base:   ${OLD_TAG}  (branch ${OLD_BRANCH})"
echo "New base:   ${NEW_TAG}  (branch ${NEW_BRANCH})"
echo "Your commits to carry over:"
git log --reverse --no-merges --format='  %h %s' "${OLD_TAG}..${OLD_BRANCH}"

git switch -c "${NEW_BRANCH}" "${NEW_TAG}"

if ! git cherry-pick --no-merges "${OLD_TAG}..${OLD_BRANCH}"; then
  cat >&2 <<EOF

Cherry-pick stopped on a conflict. To finish by hand:
  1. fix the files listed by 'git status', then 'git add <files>'
  2. git cherry-pick --continue      (repeat until done)
  3. set K10_UPSTREAM_TAG="${NEW_TAG}" in k10/k10.env and commit it
  4. k10/build.sh
To give up: git cherry-pick --abort && git switch ${OLD_BRANCH} && git branch -D ${NEW_BRANCH}
EOF
  exit 1
fi

sed -i "s|^K10_UPSTREAM_TAG=.*|K10_UPSTREAM_TAG=\"${NEW_TAG}\"|" k10/k10.env
git commit -q -m "chore(k10): move base to ${NEW_TAG}" k10/k10.env

echo
echo "Done. Branch ${NEW_BRANCH} is ${NEW_TAG} + your changes."
echo "Next: k10/build.sh"
