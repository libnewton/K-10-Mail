#!/usr/bin/env bash
# Runs spotlessApply in Docker and copies the reformatted files back.
#
# Usage: k10/format.sh <module-path> [<module-path>...]
# Example: k10/format.sh feature/navigation/drawer/siderail
#
# Only tracked files below the given paths are written back to the checkout.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=k10.env
source "${SCRIPT_DIR}/k10.env"
[ "$#" -gt 0 ] || { echo "usage: k10/format.sh <module-path>..." >&2; exit 1; }

tasks=()
for path in "$@"; do
  path="${path%/}"
  [ -f "${REPO_DIR}/${path}/build.gradle.kts" ] || { echo "No Gradle module at ${path}" >&2; exit 1; }
  tasks+=(":${path//\//:}:spotlessApply")
done

docker build -q -t "${K10_IMAGE}" "${SCRIPT_DIR}" > /dev/null
docker run --rm \
  -v "${REPO_DIR}:/repo:ro" \
  -v "${REPO_DIR}:/repo-rw" \
  -v "${K10_GRADLE_VOLUME}:/gradle-home" \
  -e "K10_PATHS=$*" \
  "${K10_IMAGE}" \
  bash -euo pipefail -c '
    mkdir -p /work/src
    (cd /repo && git ls-files -z | tar --null --ignore-failed-read -cf - -T -) | tar -xf - -C /work/src
    cd /work/src
    ./gradlew --no-daemon -q "$@"
    for path in ${K10_PATHS}; do
      git -C /repo ls-files -z -- "${path}" | while IFS= read -r -d "" f; do
        if ! cmp -s "/work/src/${f}" "/repo/${f}"; then
          cat "/work/src/${f}" > "/repo-rw/${f}"
          echo "formatted: ${f}"
        fi
      done
    done
  ' _ "${tasks[@]}"
