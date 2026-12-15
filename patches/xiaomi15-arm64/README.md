# 小米 15 arm64-v8a 构建

本补丁只修改根 `build.gradle`。统一设置 `ndk.abiFilters`，使管理器及 `api/rish` 的原生构建和 APK 打包仅使用 `arm64-v8a`。应用包名为 `moe.shizuku.privileged.api`，编译和目标 SDK 为 36，最低 SDK 为 24。多用户测试候选为 `14.0.43-next.11`，`versionCode` 为 2222（`.10` 为 2221，`.9` 为 2220）。Debug 文件名为 `shizuku-v14.0.43-next.11-debug.apk`。见[多用户与工作资料](../hiding-restore-delay/README.md#多用户与工作资料)。

CI 从生成的 APK 检查 `lib/`，要求存在原生库且 ABI 集合恰为 `arm64-v8a`。正式签名及从上游迁移的操作见[维护入口](../../README.md#正式签名和安装)。
