#!/usr/bin/env bash
set +x
set -euo pipefail

for name in KEYSTORE KEYSTORE_PASSWORD KEYSTORE_ALIAS KEYSTORE_ALIAS_PASSWORD; do
    if [[ -z "${!name:-}" ]]; then
        printf 'Missing signing secret %s\n' "$name" >&2
        exit 1
    fi
done

tools_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd -- "${1:?Usage: bash tools/sign-release.sh APPLICATION_CHECKOUT}"
if [[ -e signing.properties || -L signing.properties ]]; then
    printf 'Use a generated checkout without an existing signing.properties.\n' >&2
    exit 1
fi

umask 077
signing_dir=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/shizuku-signing.XXXXXXXX")
cleanup() {
    if [[ -L signing.properties && $(readlink -- signing.properties) == "$signing_dir/signing.properties" ]]; then
        rm -- signing.properties
    fi
    rm -f -- "$signing_dir/signing.properties" "$signing_dir/release.keystore"
    rmdir -- "$signing_dir"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

keystore="$signing_dir/release.keystore"
printf '%s' "$KEYSTORE" | base64 --decode > "$keystore"
unset KEYSTORE
certificate=$(keytool -exportcert -keystore "$keystore" -alias "$KEYSTORE_ALIAS" \
    -storepass:env KEYSTORE_PASSWORD 2>/dev/null | sha256sum) || {
    result=$?
    printf 'Could not read the signing certificate from the supplied keystore and alias.\n' >&2
    exit "$result"
}
expected_digest=${certificate%% *}

# signing.gradle reads these values with Java Properties.load(InputStream).
python3 - "$keystore" > "$signing_dir/signing.properties" <<'PY'
import os
import sys

fields = {"KEYSTORE_FILE": sys.argv[1]}
for name in ("KEYSTORE_PASSWORD", "KEYSTORE_ALIAS", "KEYSTORE_ALIAS_PASSWORD"):
    fields[name] = os.environ[name]

for key, value in fields.items():
    units = value.encode("utf-16-be")
    escaped = "".join(f"\\u{hi:02x}{lo:02x}" for hi, lo in zip(units[::2], units[1::2]))
    print(f"{key}={escaped}")
PY
ln -sT -- "$signing_dir/signing.properties" signing.properties
unset KEYSTORE_PASSWORD KEYSTORE_ALIAS KEYSTORE_ALIAS_PASSWORD

./gradlew --no-daemon --console=plain :manager:assembleRelease
shopt -s nullglob
apks=(manager/build/outputs/apk/release/*.apk)
python3 "$tools_dir/verify-abi.py" "${apks[@]}"

apksigner="$ANDROID_HOME/build-tools/37.0.0/apksigner"
verification=$("$apksigner" verify --print-certs "${apks[0]}")
# Build Tools 37 labels signers by scheme. The same cert can appear more than once.
digest=$(sed -n 's/^.* certificate SHA-256 digest: //p' <<< "$verification" | sort -u)
if [[ "$digest" != "$expected_digest" ]]; then
    printf 'APK signing certificate differs from the supplied keystore certificate.\n' >&2
    exit 1
fi
printf 'APK signing certificate SHA-256 %s\n' "$digest"
