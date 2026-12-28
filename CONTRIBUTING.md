# Contributing

[简体中文](CONTRIBUTING.zh-CN.md)

Thanks for considering a contribution to Precision LandFix.

## Before opening an issue

- Confirm that the server is Counter-Strike: Source, Linux i386 (32-bit), 100 tick and gravity 800.
- Check the exact server file SHA-256 and GNU build ID in `docs/setup.md`.
- Include the SourceMod version, extension versions, plugin status output and relevant logs.
- Do not include proprietary game binaries, player personal data, passwords or private server credentials.

## Changes

- Keep movement changes narrowly scoped and fail closed when assumptions are not met.
- Do not weaken server identity, bounds, trace, rollback or conflict checks without a documented test case and review.
- Update both English and Simplified Chinese documentation when behavior or configuration changes.
- Add or update tests for policy and validation changes.
- Do not submit code copied from projects whose license does not permit redistribution. Identify upstream sources and preserve required notices.

## Pull requests

Describe the problem, the behavioral change, supported environment, test commands and any limitations. Do not claim engine-level validation from host-side tests alone.

By submitting a contribution, you agree that it is offered under the repository's GPL-3.0-only license, unless a separate written agreement says otherwise. You retain copyright in your contribution.
