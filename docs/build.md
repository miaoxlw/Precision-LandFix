# Build and verification

After extraction run `sha256sum -c SHA256SUMS` in the project root. Investigate any failure before building. This checks the packaged files. [Check the server module separately](setup.md) before installation.

Replace `/path/to/spcomp64` with the actual compiler path. Its directory must contain `include/`. The 64 in `spcomp64` describes the compiler running on the build host. The game server must still be 32-bit. The last command reproduces the optional offline scan.

Use SourceMod 1.12.0.7268, with its stock includes. From the package root:

```bash
bash build.sh /path/to/spcomp64
python3 -B tests/check.py
python3 -B tools/check_game.py
python3 tools/scan.py
```

The optional scan needs NumPy. The policy checks use g++ and an ELF fixture adapter. They do not execute the engine or a SourcePawn VM. The gamedata test checks layout and expected names. For a reviewed rebuild, refresh SHA256SUMS using the following command from a clean staging tree without version-control metadata.

```bash
find . -type f ! -name SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > SHA256SUMS
```

Keep the distributed source, build scripts and license together. Only refresh the manifest for your own reviewed build. Never change it to silence an integrity error on a download.

[简体中文](build.zh-CN.md)
