#!/usr/bin/env bash
# Builds a signed K10 Mail release APK inside Docker.
#
# Usage: k10/build.sh [extra gradle args...]
#
# Nothing is installed on the host. The script
#   - builds the Docker image from k10/Dockerfile (cached after the first run),
#   - mounts the repository read-only and copies the tracked files (with your
#     uncommitted edits) into the container,
#   - applies k10/rebrand.sh to that copy,
#   - builds and signs the APK with the key from $K10_SIGNING_DIR,
#   - writes the APK to k10/out/.
# Gradle downloads are kept in the Docker volume $K10_GRADLE_VOLUME.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=k10.env
source "${SCRIPT_DIR}/k10.env"

case "${K10_SIGNING_DIR}" in
  /*) SIGNING_DIR="${K10_SIGNING_DIR}" ;;
  *)  SIGNING_DIR="${REPO_DIR}/${K10_SIGNING_DIR}" ;;
esac

if [ ! -f "${SIGNING_DIR}/k9.release.signing.properties" ]; then
  echo "No signing key found in ${SIGNING_DIR}." >&2
  echo "Run k10/create-keystore.sh once (or restore your backup of that folder)." >&2
  exit 1
fi

OUT_DIR="${SCRIPT_DIR}/out"
mkdir -p "${OUT_DIR}"

echo ">> Building Docker image ${K10_IMAGE}"
docker build -t "${K10_IMAGE}" "${SCRIPT_DIR}"

echo ">> Building ${K10_GRADLE_TASK} in Docker"
docker run --rm \
  -v "${REPO_DIR}:/repo:ro" \
  -v "${SIGNING_DIR}:/signing:ro" \
  -v "${OUT_DIR}:/out" \
  -v "${K10_GRADLE_VOLUME}:/gradle-home" \
  -e K10_GRADLE_ONLY="${K10_GRADLE_ONLY:-0}" \
  "${K10_IMAGE}" \
  bash /repo/k10/container-build.sh "$@"
