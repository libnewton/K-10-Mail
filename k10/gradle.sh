#!/usr/bin/env bash
# Runs any Gradle tasks in the Docker build environment (on a rebranded copy).
#
# Usage: k10/gradle.sh <gradle tasks and args...>
# Example: k10/gradle.sh :feature:navigation:drawer:siderail:testDebugUnitTest
#
# Handy for checking a module after an upstream update without building the
# whole APK. Uses the same image, Gradle volume and signing folder as build.sh.
set -euo pipefail
[ "$#" -gt 0 ] || { echo "usage: k10/gradle.sh <gradle tasks...>" >&2; exit 1; }
K10_GRADLE_ONLY=1 exec "$(dirname "${BASH_SOURCE[0]}")/build.sh" "$@"
