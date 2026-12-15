# 小米 15 arm64-v8a 构建

本补丁只修改根 `build.gradle`。统一设置 `ndk.abiFilters`，使管理器及 `api/rish` 的原生构建和 APK 打包仅使用 `arm64-v8a`。应用包名为 `moe.shizuku.privileged.api`，编译和目标 SDK 为 36，最低 SDK 为 24。版本为 `14.0.43-next.12`，`versionCode` 为 2223（`.11` 为 2222）。正式安装包为 `shizuku-v14.0.43-next.12-release.apk`，调试包为 `shizuku-v14.0.43-next.12-debug.apk`。

根工程的 `hidingSharedDefaults = true` 让[隐藏补丁](../hiding-restore-delay/README.md)在没有显式选择时采用自用默认值，即共享会话、退出关闭应用和 60 秒延迟。通用补丁在管理器模块读取该构建选项，缺省为两项关闭和 10 秒。包名和签名不参与偏好来源判断。

CI 从生成的 APK 检查 `lib/`，要求存在原生库且 ABI 集合恰为 `arm64-v8a`。正式签名及从上游迁移的操作见[维护入口](../../README.md#正式签名和安装)。
