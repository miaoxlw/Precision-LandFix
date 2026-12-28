# Security policy

[简体中文](SECURITY.zh-CN.md)

## Supported release

Version 1.0.0 is unreleased. Security reports about the current source code are welcome.

## Reporting a vulnerability

Please do not publish exploit details in a public issue. Contact the maintainer privately through the contact method listed on the project hosting profile. Include the affected version, supported server build identity, reproduction steps and relevant logs. Redact player identifiers, credentials and private addresses.

There is no guaranteed response-time SLA while the project is maintained by an individual.

## Operational safety

Keep the plugin unloaded if server identity checks fail, if it enters its locked state, or if a conflicting movement or height correction plugin is active. Do not bypass the fail-closed checks on a production timer server.
