# 服主指南

## 安装前：先确认服务器是否兼容

PLF 不是通用的 CS:S 插件。安装前请逐项核对：

| 项目 | 要求 | 说明 |
|---|---|---|
| 游戏 | Counter-Strike: Source | 不适用于 CS2 或其他 Source 游戏 |
| 服务端平台 | 经验证的 Linux i386（32 位）服务端版本 | 必须同时匹配下方文件 SHA-256 与 GNU build ID |
| Tickrate | 100 tick | 本版本的运动步长假设为 0.01 秒 |
| 重力 | 800 | 使用服务器实际生效的重力值 |
| SourceMod | 1.12 | 需有对应版本的运行环境 |
| 扩展/组件 | SDKTools、DHooks | 用于插件的引擎接口与 Hook |
| 安装工具 | Python 3、binutils、GNU coreutils | 安装脚本会调用相关工具 |
| 计时器 | shavit（可选） | 仅支持 Style 0 且 easybhop 开启；无计时器服务器须明确启用 standalone |

i386 指游戏服务端模块的 32 位 x86 架构。即使宿主机运行 64 位 Linux，也要检查实际使用的 `cstrike/bin/server_srv.so`。在项目根目录执行以下命令，将路径替换为实际路径。使用容器时，请选用该实例加载的文件。

```bash
python3 tools/guard.py /path/to/cstrike/bin/server_srv.so
```

成功时脚本输出文件信息，安装器也会自动执行这项检查。若显示 `GUARD REFUSED`，请先检查路径、读取权限、binutils 和构建标识，解决问题后再安装。

**经验证的服务端版本标识**

| 校验项 | 必须匹配的值 |
|---|---|
| Server file SHA-256 | `331616fcafacfd9b363b417cf29bc51cc439dd517e925643ce805e3c6eb902cd` |
| GNU build ID | `968b063cda0e89d5320b0077af356b4cc235a740` |

两个标识都要匹配；只匹配游戏名称、架构或文件版本号并不足够。插件直接访问引擎移动数据。更新游戏后如果校验失败，请停用插件，切勿绕过检查。

## 安装与停用

**从源码安装时**，先核对下载包的校验清单，再按[构建与验证](build.zh-CN.md)编译插件。确认已生成 `addons/sourcemod/plugins/disabled/precision_landfix.smx` 后再运行安装脚本。发行包已包含该文件时可跳过编译。

1. 结束计时，卸载其他修改起跳或落地高度的插件。先备份现有配置。
2. 在解压目录运行 `bash install.sh /实际路径/cstrike`。安装器保留已有配置，遇到未知的同名二进制文件会停止。
3. 在服务端控制台执行 `sm plugins load disabled/precision_landfix`，再执行 `sm_plf_status` 检查状态。

   | 检查项 | 使用 shavit 且启用修正时的预期值 |
   |---|---|
   | `ready` | `1` |
   | `enabled` | `1` |
   | `locked` | `0` |
   | `shavit` | `1` |

   若结果不符，先不要投入计时服使用；保存服务端日志并检查依赖、构建身份和插件加载错误。
4. 停用时执行 `sm plugins unload disabled/precision_landfix`。默认安装到 disabled 目录，重启服务器后需要重新加载。

**没有计时器时**，仅在确认没有 shavit 或其他计时器的服务器上，将 `sm_plf_standalone` 设为 `1`。此时预期 `shavit=0`，其余三项与上表相同。PLF 无法识别所有第三方计时器。若本次加载期间曾检测到 shavit，卸载 shavit 后不会自动转为独立模式。

`ready=1` 表示配置已执行，`enabled=1` 表示服务端环境和全局模式允许修正。两者都不能保证某一跳通过检查。`shavit=1` 只表示所需接口可用，玩家还需处于 Style 0 并开启该风格的 `easybhop`。

## 设置


持久设置在 `cstrike/cfg/sourcemod/precision_landfix.cfg`。控制台修改立即生效，不要在计时中切换。

| 配置项 | 默认值 | 可选值 | 用途 |
|---|:---:|---|---|
| `sm_plf_mode` | `2` | 0 关闭 · 1 Short · 2 Long | 起跳周期 |
| `sm_plf_ground` | `1` | 0 Strict · 1 Balanced | 平台支撑条件 |
| `sm_plf_practice_override` | `0` | 0 关闭 · 1 开启 | 允许停表练习时自选模式 |
| `sm_plf_standalone` | `0` | 0 关闭 · 1 开启 | 仅用于无计时器的独立服务器 |
| `sm_plf_profile` | `0` | 0 关闭 · 1 开启 | 统计高度修正耗时 |

### 玩家怎样确认当前模式？

在游戏聊天框输入 `!plf status`。`server` 是全服模式，`effective` 是当前对您生效的模式，`override=-1` 表示沿用全服设置。`ground` 对应上表的支撑策略。模式决定目标高度，支撑策略决定哪些平台边缘可以接受修正。

个人选择仅适用于已开启修正和个人覆盖的 shavit 服务器。玩家需要存活，使用符合条件的 Style 0，并完全停止计时。暂停计时仍不满足要求。

1. 输入 `!plf practice`，确认返回 `Practice=1`。
2. 输入 `!plf short`、`!plf long` 或 `!plf off` 选择模式。
3. 输入 `!plf reset` 可清除偏好，仍保留练习状态。

死亡、切换风格、开始计时或换图都会清除偏好。开始计时不会撤销起跳时已发生的修正，正式计时服应保持个人覆盖关闭。

## 平台边缘怎么选？

Strict 要求碰撞箱底部四角都有同高支撑。Balanced 还允许至少两个角同高、其余角悬空且中心命中同一高度。这里的“同高”要求各命中点与参考面的高度差绝对值小于 0.065u。检测到超出容差的支撑时，两种策略都会跳过。上方 2u 净空检查只覆盖起跳附近，跳起来仍可能碰到天花板。

![平台边缘的支撑检查](img/support.zh-CN.svg)

## 如何排查没有修正的跳跃？

在服务端控制台执行 `sm_plf_status`。若 `locked=1`，先卸载插件并保存错误日志，查明原因后再加载。换图会重置统计，但不会解除锁定。

用真人玩家在开阔平地站立连跳，对比前后两次输出。机器人、关闭修正的玩家和不符合风格要求的玩家会在统计前被过滤。

| 字段 | 如何解读 |
|---|---|
| `attempts` | 通过初筛的检测次数，不能用作全部跳跃次数 |
| `eligible` | 通过检查的次数。高度误差不超过 0.0001u 时无需写入 |
| `committed` | 写入后引擎返回起跳成功的次数，不统计最终落地步数 |
| `short` / `long` | 按模式拆分的 `committed` |
| `partial` | `committed` 中不足四角支撑的次数，已计入总数 |
| `reverted` | 尝试恢复原始高度的次数 |
| `skip[n]` | 因原因码 n 跳过的次数，仅显示非零项 |

例如，`eligible` 增加但 `committed` 没有增加，可能只是玩家已经处在目标高度。若 `skip[20]` 增加，请检查起跳时的耐力残值。

跳过码 1 表示移动状态、水或地面实体，2 为尺寸，3 为上方空间，4 为地面检测，5 为初始间隙，6 为支撑，7 为目标位置，9 为中心检测，20 为耐力，21 为按键或出水跳，22 为数据范围，23 为垂直速度，24 为蹲姿或碰撞箱。

[English](setup.md)
