# 隐藏会话与延迟退出

隐藏会话支持六类规则，包括开发者选项总开关、USB 调试、无线调试、无障碍、私人 DNS 和 VPN。Shizuku 的受控打开入口先检查权限和读回是否可用，在写入前保存原值并在启动前确认所选规则。写入或确认失败时取消启动，尽力撤销本次改动。恢复无法确认时保留记录供重试。系统桌面的直接打开在事后观测，启用“重新启动应用”时，跳板执行同样的启动前确认。

Android 17（API 37）起，普通 `Settings.Global` 读取可能返回伪零。应用以自己的 UID 和已有 `DUMP` 权限运行短时 `/system/bin/dumpsys -t 2 settings`。AOSP 允许应用域执行该系统二进制并查找 `settings` 服务。`SettingsService` 检查调用方的 `DUMP` 权限，`SettingsProvider` 在锁内输出全局设置的真实值。[公开读取的遮蔽逻辑](https://android.googlesource.com/platform/frameworks/base/+/refs/heads/android17-release/core/java/android/provider/Settings.java#3846) · [SettingsService](https://android.googlesource.com/platform/frameworks/base/+/refs/heads/android17-release/packages/SettingsProvider/src/com/android/providers/settings/SettingsService.java#57) · [SettingsProvider](https://android.googlesource.com/platform/frameworks/base/+/refs/heads/android17-release/packages/SettingsProvider/src/com/android/providers/settings/SettingsProvider.java#974) · [应用域执行规则](https://android.googlesource.com/platform/system/sepolicy/+/refs/heads/android17-release/private/app.te#333) · [服务类型](https://android.googlesource.com/platform/system/sepolicy/+/refs/heads/android17-release/public/service.te#235) · [服务查找规则](https://android.googlesource.com/platform/system/sepolicy/+/refs/heads/android17-release/private/untrusted_app_all.te#94)

读原值、验证写入和确认恢复各使用一次本地快照，只提取 `GLOBAL SETTINGS (user 0)` 中的 `development_settings_enabled`、`adb_enabled` 和 `adb_wifi_enabled`。单次读取最多等待 3 秒，输出上限为 4 MiB。三项都选中时，必须全部读回实际值 `0` 才会发出目标 Intent。可确认的 `null` 原值会随恢复记录保存。日志区分权限预检、原值读取、写入、验证与恢复，记录 SDK、权限与 Binder 存活状态、目标键名或原因。dump 内容只在本地内存中处理。

解析器通过记录头的 `name` 字段精确识别目标。可辨识的无关记录允许额外字段、空白差异和多行值，值中提到目标键不参与匹配。只有无关记录后允许普通续行。目标行仍需整行校验，值限 `0`、`1` 和 `{null}`。只有非空且边界完整的表中确实缺失的键才能按未设置处理。拒绝、超时、截断、空表、异常分区、畸形或重复的目标记录都会使快照失败，不回退到普通读取。`HidingSettingsReaderTest` 用合成样例复现了 `.7` 对无关记录报 `invalid_global_row` 的情况，实机触发行未知。

前台监控仍约每 1.2 秒检查一次，无需小米专用事件。当前用户实际加入会话的应用和原始值会持久化。全部成员离开前台后开始计时，任何成员返回都会取消等待。隐藏设置中的“退出延迟（秒）”默认 60，可设为 1–3600 的整数。进程重启后保留会话，从重新观测到成员全数离开时开始计时。旧记录缺少成员时，可在隐藏设置里手动恢复已记录的值。缺少原始值的旧开关由用户在 Android 设置里确认后再继续。

到期退出和通知、设置页里的“结束隐藏会话”共用串行流程。手动操作立即开始，不等待退出延时。流程取得可用的 Shizuku Binder 后，按当前 Android 用户强行停止会话成员，确认所有成员处于停止状态，再恢复原始设置。停用规则、服务丢失及重启都会保留恢复记录。恢复 VPN 时使用已记录的客户端，确认它重新连接后才清除记录。

自 `14.0.43-next.6` 起，手动结束只影响当次会话。成功后继续监控已配置的规则，下次打开符合规则的应用会再次启动隐藏或按配置重新启动应用。强停前的旧前台事件不触发重入，新的前台事件无需等待。旧暂停机制和“恢复隐藏”入口已移除；升级后忽略旧暂停标记，备份仍排除该标记。旧原值、未完成的会话和失败记录仍按原有入口恢复。

只有正常活动会话使用[版本说明所列的简明通知文案](../../README.md#版本说明)。若只有恢复记录、无法观测前台或退出失败，通知显示对应状态，并保留恢复或重试操作。

断线退出最多等待 15 秒取得可用 Binder。重连使用当前运行或配置的启动方式，仅临时开启既有已授权 ADB 连接所需的开关，已有 Root 授权时无需开启调试。“无 Wi-Fi 启动”（`WIRELESS_NO_NETWORK`）先开启 USB 调试唤起 adbd，优先使用已有经典 TCP 端口，即使上次使用 TLS。经典连接不可用且尚未发出启动命令时，再尝试无线调试及现有 TLS 连接。每个临时开关在写入前单独保存回滚值，开发者选项总开关保持原状态。重连沿用已有端口配置、本机服务发现和授权密钥。启动命令发出后继续等待可用 Binder。15 秒到期仍会执行回滚，随后在命令发出的 30 秒内避免重复启动。

`.4` 的退出重连只读加载应用已保存的 ADB 身份，支持 Android Keystore（含没有模式标记的旧记录）和已标记的软件包装。即使 Keystore 已有可用密钥，也不再写模式标记。此路径不创建或替换密钥，不迁移存储，也不重新配对。身份缺失或不可读时，退出仍会尝试回滚临时开关，并保留会话成员与原值供重试。普通启动和配对仍用原有初始化路径。

当前网络无法提供既有连接、用户已手动停止 Shizuku、强行停止或读回失败时，保留恢复记录，尝试撤回全部临时调试改动并提供手动重试。自动退出失败后不会自行重试。退出仍需要可用 Binder 来强行停止会话成员或恢复 VPN。Android 17 无无线网络时，自动重连需要已授权且可用的经典 TCP 连接，无现成授权路线时需要手动连接。调试开关随恢复或临时回滚导致 Binder 断开后，应用仍可在本地确认设置。VPN 需要能确认当前用户的 VPN 客户端及其连接状态。

`.5` 在无障碍恢复与失败回滚时按 [AOSP Android 17 的组件集合语义](https://android.googlesource.com/platform/frameworks/base/+/refs/heads/android17-release/services/accessibility/java/com/android/server/accessibility/AccessibilityManagerService.java#3246)比较持久设置中的服务列表，接受顺序、全写与简写的差异。已确认的 `null`、空串和冒号间的空字段不表示任何组件；读取失败、畸形的非空字段以及服务缺项或多项均不能确认。快照保持原样，必要时按原顺序写回原始值，只写已保存的键。

无障碍读回首轮相符即可通过，否则在同一个 3 秒窗口内只复读已保存的无障碍键，不重复写入。若也保存了总开关，必须在同一轮确认它已恢复。读回仍不符或写入失败时保留会话和原值。未确认日志复用原有恢复日志，只报告原因和数量，不记录设置值、组件名或包名。`HidingSettingsRestoreTest` 使用中性合成值覆盖等价比较、失败诊断、单键旧记录、延迟收敛和共享截止时间。

`HidingSessionTest` 使用中性应用样例覆盖计时与取消、多个会话成员的退出顺序、停止失败及重试、无 Wi-Fi 路线选择、双开关回滚、重连超时、迟到 Binder 后的重试和旧值读取。`HidingSettingsReaderTest` 使用符合 AOSP 17 文本格式的中性样例，覆盖完整表读回、错误响应、真实原值和模拟 Binder 断开后的确认。

`HidingRecoveryTest` 验证旧暂停标记不影响规则、确认未知原值时保留仍需恢复的已存原值、恢复完成后无需额外操作，以及只剩故障记录时仍可重试。`HidingHoldTest` 验证强停前的缓存事件不会触发新会话，强停后的新前台事件可立即参与判断。

`AdbKeyStorageTest` 使用合成密钥、模拟 Keystore 读取和内存存储验证只读加载。当前 Keystore、无标记的旧 Keystore 和软件模式都必须由夹具的原身份完成签名；身份缺失或不可读时不得写入或创建替代身份。

`.3` 对 `{null}` 的右花括号补齐转义，避免 Android ICU 在初始化时拒绝编译正则。整值匹配、首个捕获组和设置值解析均保持不变。安装 PyICU（如 Ubuntu 的 `python3-icu`）后，可在重放的应用根目录运行 `python3 manager/src/test/python/test_hiding_debug_value_icu.py -v`，用宿主机 ICU 验证旧模式拒绝编译、当前源码模式能编译，并检查合法值、畸形值和捕获组。该测试不需要设备。

Android 17 实机 ROM 上的应用域读回与会话行为待验。正式 ARM64 包发布后，由用户在无 Wi-Fi 启动场景用中性应用确认三项开关的受控打开、失败回滚、使用已有身份断线重连、通知结束会话和强停后的原值恢复。设备上的桌面直接打开、跨应用切换、回到前台及手动结束后立即重开也有待验证。

无障碍恢复修复尚未在实机验证。现有 Android 17 实机记录仅显示 Binder 恢复后服务列表读回不匹配，未记录保存值和读回值，不能确定不匹配的原因。待在设备上确认退出和失败回滚后，已保存的服务集合与总开关都恢复。

## 系统通知类别

自 `14.0.43-next.7` 起，在 Android 8.0 及以上首次启动监控服务后，可在系统设置 → 应用 → Shizuku → 通知中分别调整两个类别：

- **隐藏（空闲监控）**：仅用于监控可用、正在等待名单应用的常规通知。可在系统通知设置中单独关闭，不影响原「隐藏」类别。
- **隐藏**：沿用原渠道及其已有系统设置。活动会话、监控不可用、失败或恢复状态，以及服务显示的强制深色模式和旋转控制状态，仍在这里。活动会话的「结束隐藏会话」和需要处理时的恢复或重试操作保持不变。

两个类别默认可见，仍遵循 Android 的通知权限和前台服务显示规则；没有应用内通知开关。Android 7.x 沿用原有通知行为，不区分渠道。

JVM 回归测试核对类别和状态切换时使用的通知 ID。设备端的类别独立控制、状态切换后是否只保留当前通知，以及进程重启和覆盖安装后的显示与操作仍待实机验证。
