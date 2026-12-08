#!/usr/bin/env bash
set -euo pipefail

sdkmanager="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
"$sdkmanager" --licenses < <(yes) > /dev/null
"$sdkmanager" --install "platforms;android-36" "build-tools;37.0.0" \
    "ndk;29.0.14206865" "cmake;3.31.6"
