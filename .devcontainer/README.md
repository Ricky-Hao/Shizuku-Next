# Android development container

The container uses a Linux x86-64 Android toolchain with JDK 21, Android SDK 36, Build Tools 37.0.0, NDK 29.0.14206865 and CMake 3.31.6. The repository's Gradle wrapper selects Gradle 8.14.

Open the repository in Dev Containers or in a Coder Workspace using the `kubernetes-devcontainer` template. Use `rickyhao/dev` when setting up the Workspace from this fork.

Run these commands from the repository root. The submodule command is also safe to run after the container's `postCreateCommand` has finished.

```sh
 git submodule update --init --recursive
 ./gradlew --console=plain :manager:testDebugUnitTest :manager:assembleDebug
```

Gradle downloads its dependencies on the first build. Debug APKs use the default debug key and are written to `manager/build/outputs/apk/debug/`.
