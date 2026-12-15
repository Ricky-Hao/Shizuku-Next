# Android 17 用户与应用枚举

这份补丁只包含 `manager/src/main/java/moe/shizuku/manager/utils/ShizukuSystemApis.kt` 和 `server/src/main/java/rikka/shizuku/server/util/` 下的 `UsersCompat.java`、`InstalledPackagesCompat.java`。隐藏会话另见[下一份补丁](../hiding-restore-delay/README.md)。

`InstalledPackages.all` 先调用 `ShizukuSystemApis.getUsers`，再逐用户调用 `getInstalledPackagesAsShell`。基线的管理器在这两处都直接调用旧版兼容库，服务端已有的兼容处理没有覆盖这条路径。本补丁让管理器通过 `ShizukuBinderWrapper` 把已授权的 Binder 交给两份兼容代码。

- 用户枚举从平台 `IUserManager` 接口查找单布尔和三布尔签名，避免在非公开代理类上调用方法。读取失败时保留已有缓存，没有缓存时只返回当前用户，避免将临时回退写入缓存。
- 包枚举按系统版本选择 flags 类型，兼容 `ParceledListSlice` 和 `PackageInfoList`。反射查找使用平台名称，去掉依赖 Release 混淆后可能改名的 `rikka.hidden.compat.Services.packageManager`。单包查询保留基线方法，另提供已拿到 Binder、启动尚未结束时的读法。

来源为 wanam（karamimed@gmail.com）在 [PR #369](https://github.com/rushiranpise/Shizuku-Next/pull/369) 的[应用枚举](https://github.com/wanam/Shizuku-Next/commit/0f11f6ad1d550344263f7ed1cb2c3bd6b074f952)和[用户枚举](https://github.com/wanam/Shizuku-Next/commit/f6c1a5dd6d55a449230c5b5cbd107231506022e4)。按固定基线适配，用户缓存和公开接口查找也参考同一作者的 `79f3b62ccb`、`10e2827c0c`、`772bbc4478` 中相应片段。补丁包含所需源码，重放无需获取 PR 或更换 API。

授权、ROM 返回格式、跨用户可见性以及混淆构建仍需实机核对。断线时名单可能只有本机用户的可见应用，已有其他资料的选择继续保留。列表缓存不用于判断资料是否可操作。
