#!/usr/bin/env bash
# Creates the K10 Mail release signing key. Run ONCE, then back up the folder.
#
# Usage: k10/create-keystore.sh
#
# Creates in $K10_SIGNING_DIR (default: .signing/ in the repo, ignored by git):
#   k10-release.jks                 the keystore (RSA 4096, valid ~100 years)
#   k9.release.signing.properties   passwords + alias, read by the Gradle build
#
# keytool runs inside the build Docker image, so no JDK is needed on the host.
# Android only accepts an update if it is signed with the SAME key. Losing this
# folder means users (you) must uninstall and reinstall K10 Mail.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=k10.env
source "${SCRIPT_DIR}/k10.env"

case "${K10_SIGNING_DIR}" in
  /*) SIGNING_DIR="${K10_SIGNING_DIR}" ;;
  *)  SIGNING_DIR="${REPO_DIR}/${K10_SIGNING_DIR}" ;;
esac

if [ -e "${SIGNING_DIR}/k10-release.jks" ] || [ -e "${SIGNING_DIR}/k9.release.signing.properties" ]; then
  echo "A key already exists in ${SIGNING_DIR}. Refusing to overwrite it." >&2
  echo "Replacing it would make future APKs unable to update the installed app." >&2
  exit 1
fi

mkdir -p "${SIGNING_DIR}"
chmod 700 "${SIGNING_DIR}"

docker build -q -t "${K10_IMAGE}" "${SCRIPT_DIR}" > /dev/null

docker run --rm \
  -v "${SIGNING_DIR}:/signing" \
  "${K10_IMAGE}" \
  bash -euo pipefail -c '
    umask 077
    PASS="$(head -c 32 /dev/urandom | base64 | tr -d "/+=" | head -c 40)"
    keytool -genkeypair -noprompt \
      -keystore /signing/k10-release.jks -storetype PKCS12 \
      -storepass "${PASS}" -keypass "${PASS}" \
      -alias k10mail -keyalg RSA -keysize 4096 -validity 36500 \
      -dname "CN=K10 Mail" > /dev/null
    cat > /signing/k9.release.signing.properties <<EOF
# K10 Mail release signing. Read by build-plugin/src/main/kotlin/SigningExtensions.kt.
# storeFile is relative to the app-k9mail/ module directory.
k9.release.storeFile=../.signing/k10-release.jks
k9.release.storePassword=${PASS}
k9.release.keyAlias=k10mail
k9.release.keyPassword=${PASS}
EOF
    # Give the files to whoever owns the mounted folder (works for rootful Docker and rootless Podman).
    chown --reference=/signing /signing/k10-release.jks /signing/k9.release.signing.properties
    keytool -list -v -keystore /signing/k10-release.jks -storepass "${PASS}" | grep -E "SHA256:"
  '

echo "Created signing key in ${SIGNING_DIR}"
echo "BACK UP THIS FOLDER (password manager / offline storage). Never commit it."
