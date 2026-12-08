FROM eclipse-temurin:21-jdk-jammy@sha256:d8f38a1b0dd10ea48bfdd161614157d29ef6154ca86371446dcd54cadcda8faf

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates curl file git jq openssh-client python3 ripgrep sudo unzip xz-utils \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 1000 vscode \
    && useradd --uid 1000 --gid 1000 --create-home --shell /bin/bash vscode \
    && printf 'vscode ALL=(root) NOPASSWD:ALL\n' > /etc/sudoers.d/vscode \
    && chmod 0440 /etc/sudoers.d/vscode \
    && install -d -o vscode -g vscode /workspaces/Shizuku-Next

ENV ANDROID_HOME=/opt/android-sdk
ENV PATH=/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:${PATH}

# Keep these versions aligned with build.gradle and manager/build.gradle.
RUN set -eu; \
    temp_dir=$(mktemp -d); \
    curl --fail --silent --show-error --location --retry 3 \
        -o "$temp_dir/cmdline-tools.zip" \
        https://dl.google.com/android/repository/commandlinetools-linux-13114758_latest.zip; \
    printf '%s  %s\n' 7ec965280a073311c339e571cd5de778b9975026cfcbe79f2b1cdcb1e15317ee \
        "$temp_dir/cmdline-tools.zip" | sha256sum -c -; \
    unzip -q "$temp_dir/cmdline-tools.zip" -d "$temp_dir"; \
    mkdir -p "$ANDROID_HOME/cmdline-tools"; \
    mv "$temp_dir/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"; \
    rm -rf "$temp_dir"; \
    yes | sdkmanager --licenses > /dev/null; \
    sdkmanager --install "platform-tools" "platforms;android-36" "build-tools;37.0.0" \
        "ndk;29.0.14206865" "cmake;3.31.6"; \
    chown -R vscode:vscode "$ANDROID_HOME"

ENV HOME=/home/vscode
USER vscode
WORKDIR /workspaces/Shizuku-Next
