#!/usr/bin/env bash
# Turns a K-9 Mail source tree into K10 Mail.
#
# Usage: k10/rebrand.sh <source-dir>
#
# Only run this on a throw-away COPY of the sources (k10/build.sh does that
# inside Docker). The git checkout itself stays untouched, so the fork's diff
# against upstream only contains real feature changes.
#
# What it changes:
#   1. applicationId / testApplicationId in app-k9mail/build.gradle.kts
#   2. the launcher name (string "app_name") in every language
# Each step checks that it actually matched, so an upstream change that breaks
# the rename fails the build instead of silently producing a "com.fsck.k9" APK.
set -euo pipefail

SRC="${1:?usage: rebrand.sh <source-dir>}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=k10.env
source "${SCRIPT_DIR}/k10.env"

GRADLE_FILE="${SRC}/app-k9mail/build.gradle.kts"
RES_DIR="${SRC}/app-k9mail/src/main/res"

fail() { echo "rebrand: ERROR: $*" >&2; exit 1; }

# --- 1. application ID -------------------------------------------------------
grep -q '^        applicationId = "com.fsck.k9"$' "${GRADLE_FILE}" \
  || fail "applicationId line not found in ${GRADLE_FILE} (upstream changed it?)"
grep -q '^        testApplicationId = "com.fsck.k9.tests"$' "${GRADLE_FILE}" \
  || fail "testApplicationId line not found in ${GRADLE_FILE}"

sed -i \
  -e "s|^        applicationId = \"com.fsck.k9\"\$|        applicationId = \"${K10_APP_ID}\"|" \
  -e "s|^        testApplicationId = \"com.fsck.k9.tests\"\$|        testApplicationId = \"${K10_APP_ID}.tests\"|" \
  "${GRADLE_FILE}"
echo "rebrand: applicationId -> ${K10_APP_ID}"

# --- 2. launcher name ---------------------------------------------------------
escaped_name="$(printf '%s' "${K10_APP_NAME}" | sed -e 's/[&|\\]/\\&/g')"
count=0
while IFS= read -r -d '' file; do
  sed -i -E "s|(<string name=\"app_name\"[^>]*>)[^<]*(</string>)|\1${escaped_name}\2|" "${file}"
  count=$((count + 1))
done < <(grep -lZ 'name="app_name"' "${RES_DIR}"/values*/strings.xml)

[ "${count}" -gt 0 ] || fail "no app_name strings found below ${RES_DIR}"
grep -q "name=\"app_name\">${K10_APP_NAME}<" "${RES_DIR}/values/strings.xml" \
  || fail "default app_name was not replaced"
echo "rebrand: app_name -> '${K10_APP_NAME}' in ${count} language files"
