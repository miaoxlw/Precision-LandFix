# 构建与验证

解压后在项目根目录运行 `sha256sum -c SHA256SUMS`。任何一项失败都应先检查下载包。此清单核对随包文件，服务端的 `server_srv.so` 需在[安装前另行检查](setup.zh-CN.md)。

将 `/path/to/spcomp64` 替换为编译器的实际路径，同级目录应有 `include/`。`spcomp64` 是在构建机器上运行的编译器，名称中的 64 与游戏服务端要求的 32 位架构无关。最后一行仅用于复现离线扫描，可跳过。

使用 SourceMod 1.12.0.7268 及其原配头文件。在项目包根目录执行以下命令：

```bash
bash build.sh /path/to/spcomp64
python3 -B tests/check.py
python3 -B tools/check_game.py
python3 tools/scan.py
```

其中，`tools/scan.py` 的可选数值扫描需要安装 NumPy。策略检查使用 `g++` 和 ELF 样例适配器；这些检查不会执行游戏引擎或 SourcePawn 虚拟机。gamedata 测试检查数据布局及预期键名。

如需复核构建，可在不含版本控制元数据的干净暂存目录中，使用以下命令重新生成 `SHA256SUMS`：

```bash
find . -type f ! -name SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > SHA256SUMS
```

分发时应将项目源码、构建脚本和许可证一并保留。只有在完成自行复核的构建后，才应刷新校验清单。下载文件的完整性校验失败时，切勿通过重新生成清单来掩盖错误。

[English](build.md)
