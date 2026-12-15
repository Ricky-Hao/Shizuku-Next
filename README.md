# Shizuku-Next 小米 15 补丁集

`patches` 是 `Ricky-Hao/Shizuku-Next` 的补丁维护分支。应用源码由 [manifest.json](manifest.json) 指定的上游提交和有序标准 Git diff 生成。`14.0.43-next.12` 固定到 `rushiranpise/Shizuku-Next:master` 的 `9ef95c86ee74e101bd44e688c7d606f6b64fc643`，其中 `api` 子模块固定为 `1b11e52a0fcb4371b724ba81cdb3e46e0d1921c1`。

1. [Android 17 用户与应用枚举](patches/android17-enumeration/README.md)
2. [隐藏会话与延迟退出](patches/hiding-restore-delay/README.md)
3. [小米 15 arm64-v8a 构建](patches/xiaomi15-arm64/README.md)

## 重放和验证

使用 [Dev Container](.devcontainer/README.md)，或准备 Git、Python 3、JDK 21、Android SDK 36、Build Tools 37.0.0、NDK 29.0.14206865 和 CMake 3.31.6。已配置 `ANDROID_HOME` 和 Android 命令行工具的环境可运行 `bash tools/install-sdk.sh` 安装所需 SDK 组件。

在维护分支根目录运行下列命令。`../shizuku-next-app` 必须是一个新目录。

```sh
python3 tools/replay.py ../shizuku-next-app
(
  cd ../shizuku-next-app
  git diff --cached --check
  ./gradlew --no-daemon --console=plain --no-parallel --max-workers=1 \
    -Pkotlin.compiler.execution.strategy=in-process \
    :manager:testDebugUnitTest :manager:lintDebug :manager:assembleDebug
)
python3 tools/verify-abi.py ../shizuku-next-app/manager/build/outputs/apk/debug/*.apk
```

重放拉取固定提交的完整祖先历史和递归子模块，按清单用 `git apply --index` 应用补丁。命令输出基线、子模块和生成树 SHA。应用 checkout 的 HEAD 保持在基线，补丁已暂存。若重放失败，原目录可留作检查，重试时选择新目录。

[补丁验证工作流](.github/workflows/patches.yml) 在 `patches` 的 push 和以 `patches` 为目标的 PR 上执行上述单元测试、上游 `lintDebug`（`NewApi` 门禁）、debug 构建和 ABI 验证。设备行为与待验收场景见[隐藏会话补丁说明](patches/hiding-restore-delay/README.md)。

## 维护补丁

在独立生成的应用 checkout 中修改并暂存相关文件。当前每份补丁有独立的文件范围。按该范围对固定基线导出 `git diff --cached --binary --full-index -- <受影响路径>`，更新相应的 `changes.patch` 和说明。新增补丁时在 `patches/` 下放置 `changes.patch` 与 `README.md`，并按应用顺序更新清单。淘汰补丁时从清单移除条目，再从干净基线验证其余补丁。

更新上游时，在清单里记录新基线的完整 SHA 和对应 `api` gitlink。处理冲突后重新导出受影响的补丁，并从另一个干净 checkout 重放、测试、lint 和构建。维护提交携带清单、补丁和相关文档。

## 正式签名和安装

在 `Ricky-Hao/Shizuku-Next` 上由负责人配置 `patches-signing` GitHub Actions 环境，使部署分支规则仅允许 `patches` 分支。将 Shizuku-Next 专用的长期 keystore 所需四项凭据放入该**环境**的 Actions Secrets，以便只有受信任分支的签名任务读到它们。

| Secret | 值 |
| --- | --- |
| `KEYSTORE` | 专用 keystore 文件内容的 Base64 |
| `KEYSTORE_PASSWORD` | keystore 密码 |
| `KEYSTORE_ALIAS` | 签名密钥别名 |
| `KEYSTORE_ALIAS_PASSWORD` | 私钥密码 |

`patches` 成为默认分支后，在 Actions 中手动运行 **Shizuku-Next patches**，选择 `patches` 并勾选 `sign_release`。签名任务在该次验证通过后重新重放，按上游 `signing.gradle` 构建 release。缺少任一项会使签名任务失败。日志输出与 keystore 证书核对过的公开 SHA-256 指纹。Actions artifact `shizuku-next-arm64-<补丁提交 SHA>` 包含通过 ABI 和签名验证的 APK。

首次从上游或 debug 版迁移时，先备份需要保留的配置，再比对两个 APK 的签名证书。若证书不同，Android 会拒绝覆盖安装。需卸载旧包并安装维护版，旧应用数据会随卸载清除，安装后重新授予所需权限。以后用同一个签名证书和包名 `moe.shizuku.privileged.api`，并使用不低于已安装版本的 `versionCode` 覆盖安装。保管长期密钥和首次正式签名时的公开指纹。

## 版本说明

**`.12` 增加「暂停隐藏」和「仅恢复设置」。** `versionCode` 为 2223，包名仍为 `moe.shizuku.privileged.api`，原生库仅含 `arm64-v8a`。从 [GitHub Release](https://github.com/Ricky-Hao/Shizuku-Next/releases/tag/v14.0.43-next.12) 下载 `shizuku-v14.0.43-next.12-release.apk`。从 `.11` 正式版升级前，建议先结束隐藏会话并确认设置已恢复，再覆盖安装。请勿为安装调试包而卸载正式版，否则会丢失应用数据和恢复记录。

活动通知保留「结束隐藏会话」，另有「暂停隐藏」和「仅恢复设置」。暂停会尝试恢复设置，保留名单，直到手动继续。空闲监控也可以暂停。恢复受阻时，在隐藏设置中查看剩余项并重试。旧会话无法核实安装身份时请选择「仅恢复设置」。无障碍、VPN 和设备开关的恢复边界见[恢复说明](patches/hiding-restore-delay/README.md)。

可分别选择「共享隐藏会话」和「退出时关闭会话应用」。关闭应用可能丢失未保存的内容。自用版两项默认开启，延迟 60 秒。单独使用通用隐藏补丁时两项默认关闭，延迟 10 秒。延迟可设 0–3600 秒，0 立即恢复。旧版显式设置优先。通知显示、真实设置回写、安装升级和多用户行为仍待设备验证。

### 历史版本

`.11`（2222）引入多用户会话，`.10` 为 2221，`.9` 为 2220。下列说明记录当时行为，暂停、退出和读回以 `.12` 的恢复说明为准。

隐藏名单按 Android 用户区分同包副本。可按资料筛选，搜索 `u10:` 可查用户 10。设备开关和私人 DNS 共用首次原值，无障碍与 VPN 按用户恢复。跨资料会话需要已授权的 Shizuku 和可观测的前台，切换用户、暂停资料或连接中断时可能需要返回原用户、解锁并重试。具体限制和实机步骤见[多用户与工作资料](patches/hiding-restore-delay/README.md#多用户与工作资料)。

**`.10` 提前停止隐藏会话成员。** 从通知或设置页结束、自动倒计时到期时，Binder 和 Shell 可用就批量停止当前用户已加入的应用。普通启动仍在收尾时，保留会话，等启动不再忙碌并复核停止状态后恢复设置。等待中的退出在 Binder 到达时立即复查，保留 1.2 秒监控兜底。此次优化针对退出到成员停止的等待，启动和完整恢复耗时仍需实测。见[退出时序与复测](patches/hiding-restore-delay/README.md#退出时序与复测)。

**`.9` 调整了隐藏会话和退出流程。** 首次进入会话时保存三个调试开关的原值，Android 17 受限键由已授权的 Shizuku 按键读取。会话内依据本地写入结果与记录判断状态，停止成员后恢复并按键校验。读取限制、断线处理和设备待验项见[隐藏会话补丁说明](patches/hiding-restore-delay/README.md#三个调试开关)。

`.9` 恢复使用上游普通启动、配对、网络等待、重试和取消。退出需要服务且断开时，Hiding 请求正常启动并继续监测。`SYSTEM` 模式需先有可用服务。详见[正常启动与退出协调](patches/hiding-restore-delay/README.md#正常启动与退出协调)。

原值、已加入的成员和失败记录保留供重试。意外中断后不重演启动或退出步骤，旧记录支持手动恢复。从 `.8` 升级前，建议先结束当前会话并确认设置已经恢复。

`.9` 将启动前检查限定在隐藏名单的打开按钮和“重新启动应用”跳板。Activity 工具、收藏、自定义 Intent 与安装器“打开”沿用固定上游行为。Android 8.0 及以上根据隐藏、旋转和强制深色的实际状态选择[通知类别](patches/hiding-restore-delay/README.md#系统通知类别)，只有共享监控空闲时使用空闲类别。

`.8` 基于 `503e71f4c686b09243e68eb55ab0ed48f46951ad`，`versionCode` 为 2219（`.7` 为 2218，`.6` 为 2217，`.5` 为 2216，`.4` 为 2215，`.3` 为 2214）。该版修复 Android 17 上读取调试开关原值时，因无关设置包含多行值、额外字段或不同间距而报 `invalid_global_row` 的问题。当时目标开关仍须通过严格校验。合成样例已验证，实机的具体触发行尚未确认。

`.7` 将待机时的常规监控通知拆分为「隐藏（空闲监控）」。Android 8.0 及以上可在系统的 Shizuku 通知设置中单独关闭该类别，原「隐藏」类别及其已有设置保留。Android 7.x 沿用原有通知行为。不新增应用内开关。见[系统通知类别](patches/hiding-restore-delay/README.md#系统通知类别)。

`.6` 的正常活动会话通知（简体中文）：

- 标题：隐藏中
- 正文：关闭相关应用，恢复原设置。
- 按钮：结束隐藏会话

英文和繁体中文使用对应的简短文案。手动结束只影响当次会话，成功后继续监控。旧的暂停机制和“恢复隐藏”入口已移除，升级后忽略旧暂停标记。旧恢复记录和失败重试入口保留，详见[隐藏会话补丁说明](patches/hiding-restore-delay/README.md)。

`.5` 修复无障碍恢复和失败回滚的读回确认：按组件集合核对服务列表，在同一个 3 秒窗口内确认已保存的无障碍设置。

`.4` 修复断线退出时误拒已保存的 ADB 身份，保留 Android 17 本地设置读回与 ICU 修复。

应用源自 [Shizuku-Next 固定上游](https://github.com/rushiranpise/Shizuku-Next/tree/9ef95c86ee74e101bd44e688c7d606f6b64fc643)，按 [Apache-2.0](LICENSE) 许可。补丁结构参考 [LibreChat 补丁分支](https://github.com/Ricky-Hao/LibreChat/tree/061e22fef89260befa39f0e813f0b7e9f65ee846)，CI 签名接线参考 [sing-box](https://github.com/Ricky-Hao/sing-box/blob/678d3c3bdf163ad33209f990d79348a334c586b0/.github/workflows/build.yml)。
