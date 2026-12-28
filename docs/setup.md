# Server guide

## Requirements: check server compatibility first

PLF is not a generic CS:S plugin. Verify every requirement before installation:

| Item | Requirement | Notes |
|---|---|---|
| Game | Counter-Strike: Source | Not for CS2 or other Source games |
| Server platform | The verified Linux i386 (32-bit) server build | Both the file SHA-256 and GNU build ID below must match |
| Tickrate | 100 tick | The movement-step assumption is 0.01 seconds |
| Gravity | 800 | Check the effective server value |
| SourceMod | 1.12 | A matching runtime is required |
| Extensions | SDKTools, DHooks | Required engine interfaces and hooks |
| Install tools | Python 3, binutils, GNU coreutils | Called by the installer |
| Timer | shavit (optional) | Style 0 with easybhop only; explicitly enable standalone on a server without a timer |

i386 describes the 32-bit x86 game server module. Even on a 64-bit Linux host, check the actual `cstrike/bin/server_srv.so`. Run the following from the project root with the real path. For a container, use the file loaded by that instance.

```bash
python3 tools/guard.py /path/to/cstrike/bin/server_srv.so
```

The script prints file details on success. The installer repeats this check. If you see `GUARD REFUSED`, resolve any path, permission, binutils or build mismatch before installing.

**Verified server build identifiers**

| Check | Required value |
|---|---|
| Server file SHA-256 | `331616fcafacfd9b363b417cf29bc51cc439dd517e925643ce805e3c6eb902cd` |
| GNU build ID | `968b063cda0e89d5320b0077af356b4cc235a740` |

Both identifiers must match. Matching only the game name, architecture or a displayed version number is not sufficient. The plugin accesses native movement data. If validation fails after a game update, leave it unloaded and keep the checks in place.

## Install and unload

**Installing from source?** Verify the downloaded checksums, then follow the [build instructions](build.md). Check that `addons/sourcemod/plugins/disabled/precision_landfix.smx` exists before running the installer. Skip compilation if your distribution includes that file.

1. End active runs, unload other height fixes and back up existing settings.
2. Run `bash install.sh /absolute/path/to/cstrike` from the extracted directory. The installer preserves existing configuration and stops on an unknown binary with the same name.
3. Run `sm plugins load disabled/precision_landfix` in the server console, then run `sm_plf_status`.

   | Field | Expected with shavit and correction enabled |
   |---|---|
   | `ready` | `1` |
   | `enabled` | `1` |
   | `locked` | `0` |
   | `shavit` | `1` |

   If the result differs, do not use the plugin for timed runs. Save the server log and check dependencies, build identity and plugin load errors.
4. Unload with `sm plugins unload disabled/precision_landfix`. The disabled directory requires manual loading after a server restart.

**Without a timer**, set `sm_plf_standalone` to `1` only after confirming that neither shavit nor another timer is installed. Expect `shavit=0` with the other three fields as above. PLF cannot detect every third-party timer. Once PLF has seen shavit during its current load, removing shavit does not switch it to standalone mode.

`ready=1` means configuration has run. `enabled=1` means the environment and global mode allow correction. Individual jumps still have to pass the checks. `shavit=1` means the required interfaces are available. The player must also use Style 0 with `easybhop` enabled for that style.

## Configuration


Edit `cstrike/cfg/sourcemod/precision_landfix.cfg` for persistence. Console values are live. Change them only between runs.

| Variable | Default | Values | Purpose |
|---|:---:|---|---|
| `sm_plf_mode` | `2` | 0 Off · 1 Short · 2 Long | Takeoff cycle |
| `sm_plf_ground` | `1` | 0 Strict · 1 Balanced | Platform support |
| `sm_plf_practice_override` | `0` | 0 Off · 1 On | Allow personal settings during stopped practice |
| `sm_plf_standalone` | `0` | 0 Off · 1 On | Only for servers without a timer |
| `sm_plf_profile` | `0` | 0 Off · 1 On | Measure correction time |

### How do I check my mode?

Enter `!plf status` in game chat. `server` shows the global mode, `effective` shows the mode currently applied to you and `override=-1` means follow the server. `ground` identifies the support policy in the table above. Mode selects the target height. Support policy determines which edges qualify.

Personal choices require shavit with correction and personal overrides enabled. You must be alive, using eligible Style 0, with the timer fully stopped. Pausing is insufficient.

1. Enter `!plf practice` and check for `Practice=1`.
2. Enter `!plf short`, `!plf long` or `!plf off`.
3. Enter `!plf reset` to clear your preference while remaining in practice.

Death, style changes, timed starts and map changes clear the preference. Starting a run cannot undo an earlier takeoff correction. Leave overrides disabled on competitive servers.

## Choosing edge support

Strict requires all four corners of the player hull to agree on floor height. Balanced also accepts two or more matching corners if the others hit nothing and the center matches. Each supporting hit must differ from the reference by less than 0.065u. Both policies reject support outside that tolerance. The 2u clearance check covers only the start of a jump. You can still hit a ceiling.

![Support checks at a platform edge](img/support.svg)

## Diagnosing skipped jumps

Run `sm_plf_status` in the server console. If `locked=1`, unload PLF and save the error log. Investigate before reloading. Map changes reset counters but leave the lock in place.

Compare two readings while a human player makes standing jumps on open, level ground. Bots, players with correction off and ineligible styles are filtered before counting.

| Field | Meaning |
|---|---|
| `attempts` | Checks after initial filtering, not all jumps |
| `eligible` | Checks passed. No write is needed within 0.0001u of the target |
| `committed` | Successful engine takeoffs after a write. This does not measure landing steps |
| `short` / `long` | Breakdown of `committed` by mode |
| `partial` | Subset of `committed` with fewer than four supported corners |
| `reverted` | Attempts to restore the original height |
| `skip[n]` | Checks skipped for reason n. Only nonzero counts appear |

If `eligible` rises without `committed`, the player may already be at the target height. If `skip[20]` rises, check residual stamina at takeoff.

Skip codes: 1 movement state, water or ground entity, 2 bounds, 3 upward clearance, 4 ground trace, 5 initial gap, 6 support, 7 destination, 9 center, 20 stamina, 21 buttons or water jump, 22 data range, 23 vertical velocity, 24 crouch or hull.

[简体中文](setup.zh-CN.md)
