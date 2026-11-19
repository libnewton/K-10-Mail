#!/usr/bin/env bash
# Runs INSIDE the Docker container (started by k10/build.sh). Do not call directly.
set -euo pipefail

# shellcheck source=k10.env
source /repo/k10/k10.env

SRC=/work/src
rm -rf "${SRC}"
mkdir -p "${SRC}"

echo ">> Copying tracked files from /repo"
# Tracked files only, with their current (possibly uncommitted) content.
# Build outputs, local.properties and other ignored files are left out.
(cd /repo && git ls-files -z | tar --null --ignore-failed-read -cf - -T -) | tar -xf - -C "${SRC}"

echo ">> Rebranding to ${K10_APP_NAME} (${K10_APP_ID})"
bash "${SRC}/k10/rebrand.sh" "${SRC}"

echo ">> Installing signing config"
mkdir -p "${SRC}/.signing"
cp -a /signing/. "${SRC}/.signing/"

cd "${SRC}"
COMMIT="$(git -C /repo rev-parse --short HEAD)"
DIRTY="$(git -C /repo status --porcelain --untracked-files=no | grep -q . && echo "-dirty" || true)"

if [ "${K10_GRADLE_ONLY:-0}" = "1" ]; then
  # k10/gradle.sh: run the given Gradle tasks only, no APK handling.
  echo ">> Running gradle $*"
  ./gradlew --no-daemon "$@"
  exit 0
fi

echo ">> Running gradle ${K10_GRADLE_TASK} $*"
./gradlew --no-daemon "${K10_GRADLE_TASK}" -Pci=false "$@"

APK="$(find app-k9mail/build/outputs/apk -name '*-release.apk' -not -name '*unsigned*' | head -n 1)"
[ -n "${APK}" ] || { echo "No signed release APK found. Is the signing config valid?" >&2; exit 1; }

BUILD_TOOLS="$(ls -d "${ANDROID_HOME}"/build-tools/* | sort -V | tail -n 1)"
VERSION_NAME="$("${BUILD_TOOLS}/aapt2" dump badging "${APK}" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p")"
PACKAGE="$("${BUILD_TOOLS}/aapt2" dump badging "${APK}" | sed -n "s/^package: name='\([^']*\)'.*/\1/p")"

[ "${PACKAGE}" = "${K10_APP_ID}" ] || { echo "APK package is '${PACKAGE}', expected '${K10_APP_ID}'" >&2; exit 1; }

echo ">> Verifying signature"
if ! SIGNER_OUT="$("${BUILD_TOOLS}/apksigner" verify --print-certs "${APK}" 2>&1)"; then
  echo "${SIGNER_OUT}" | grep -v "^WARNING: META-INF/" >&2
  echo "APK signature verification failed" >&2
  exit 1
fi
echo "${SIGNER_OUT}" | grep -E 'certificate (DN|SHA-256)' || echo "${SIGNER_OUT}" | grep -v '^WARNING: META-INF/'

TARGET="/out/k10mail-${VERSION_NAME}-${COMMIT}${DIRTY}.apk"
cp "${APK}" "${TARGET}"
# Same owner as the mounted out/ folder (works for rootful Docker and rootless Podman).
chown --reference=/out "${TARGET}"
echo ">> Done: k10/out/$(basename "${TARGET}")  (package ${PACKAGE}, version ${VERSION_NAME})"
