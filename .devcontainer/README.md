# Android development container

The container uses a Linux x86-64 Android toolchain with JDK 21, Android SDK 36, Build Tools 37.0.0, NDK 29.0.14206865 and CMake 3.31.6. The repository's Gradle wrapper selects Gradle 8.14.

Open the repository in Dev Containers or in a Coder Workspace using the `kubernetes-devcontainer` template.

From the `patches` branch, follow [Replay and verification](../README.md#重放和验证) to create an independent application checkout and run the Gradle tasks there. Replay initializes the recursive submodules in that checkout.

Gradle downloads its dependencies on the first build. The generated `manager/build/outputs/apk/debug/` contains the APK signed with the debug key.
