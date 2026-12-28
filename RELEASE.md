# Precision LandFix 1.0.0

Precision LandFix lets CS:S operators choose a consistent takeoff rhythm for level-ground bunnyhopping. The default Long mode pairs with Balanced support checks to cover suitable platform edges. Choose Short for earlier ground contact.

Requires the [verified Linux i386 (32-bit) server build](docs/setup.md), 100 tick and gravity 800. Includes its own gamedata and optional shavit integration. Individual practice overrides are off by default.

Check landing points and boost zones on familiar routes before enabling the plugin for timed runs. Keep records separate across rulesets.

[Server setup](docs/setup.md) · [How it works](docs/physics.md)

## Installation and upgrades

Download either versioned ZIP or TAR.GZ asset. Both include source, the compiled plugin and configuration. GitHub's automatic source archives require a [local build](docs/build.md).

Back up your configuration, stop timed runs and unload the previous plugin. Follow the [server guide](docs/setup.md) to verify compatibility and install. The installer preserves existing settings and stops if a gamedata file of the same name differs. Back it up and review the differences first. If old variable descriptions persist after a hot reload, restart the server during maintenance.

The plugin installs into the disabled directory. Run these commands in the server console after each start.

```text
sm plugins load disabled/precision_landfix
sm_plf_status
```

[简体中文](RELEASE.zh-CN.md)
