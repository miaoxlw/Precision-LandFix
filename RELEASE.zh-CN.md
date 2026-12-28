# Precision LandFix 1.0.0

Precision LandFix 让 CS:S 服主为等高连跳选择统一的起跳节奏。默认 Long 配合 Balanced，在有足够支撑的平台边缘也能修正高度。偏好更早落地的服务器可以选择 Short。

插件适用于[经验证的 Linux i386（32 位）服务端版本](docs/setup.zh-CN.md)，要求 100 tick、重力 800。随附引擎接口配置文件（gamedata），可接入 shavit。个人练习覆盖默认关闭。

启用前请先确认常用路线的落点和加速区行为。计时服应将不同规则下的成绩分开记录。

[安装与配置](docs/setup.zh-CN.md) · [连跳原理](docs/physics.zh-CN.md)

## 安装与升级

下载带版本号的 ZIP 或 TAR.GZ 附件，两者都包含源码、已编译的插件和配置。GitHub 自动生成的源码包需[自行编译](docs/build.zh-CN.md)。

备份原配置，停止计时并卸载旧版。按照[服主指南](docs/setup.zh-CN.md)核对服务端后安装。安装器保留已有配置，遇到内容不同的同名 gamedata 会停止。请先备份并核对差异。旧版热更新后若仍显示旧参数说明，可在维护时完整重启服务端。

插件默认安装到 disabled 目录。每次启动后在服务端控制台执行以下命令。

```text
sm plugins load disabled/precision_landfix
sm_plf_status
```

[English](RELEASE.md)
