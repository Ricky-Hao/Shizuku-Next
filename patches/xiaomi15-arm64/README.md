# 小米 15 arm64-v8a 构建

在根 Gradle 配置统一设置 `ndk.abiFilters`，使管理器及 `api/rish` 的原生构建和 APK 打包仅使用 `arm64-v8a`。应用包名为 `moe.shizuku.privileged.api`，编译和目标 SDK 为 36，最低 SDK 为 24。本补丁集版本为 `14.0.43-next.8`，`versionCode` 为 2219（`.7` 为 2218，`.6` 为 2217，`.5` 为 2216，`.4` 为 2215），release 文件名为 `shizuku-v14.0.43-next.8-release.apk`。本版修复 Android 17 全局设置解析问题，保留 `.7` 的[系统通知类别](../hiding-restore-delay/README.md#系统通知类别)。

CI 从生成的 APK 检查 `lib/`，要求存在原生库且 ABI 集合恰为 `arm64-v8a`。正式签名及从上游迁移的操作见[维护入口](../../README.md#正式签名和安装)。
