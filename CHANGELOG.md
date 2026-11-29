# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.2.0] - 2026-11-29

### Added
- Prompted User Account Control (UAC) elevation (`[Y/N]`, 60-second timeout defaulting to `No`) instead of silent auto-elevation.
- `HighConfidenceOptOut` Group Policy check, `Microsoft-Windows-TPM-WMI` Event ID `1801`/`1808` telemetry, and signed 32-bit `UEFICA2023Error` decoder.
- `README.md` with Shields.io badges, architecture/timeout tables, Mermaid flowchart, and Microsoft Learn references.

### Changed
- Enforced `Set-StrictMode -Version 2.0` across all embedded PowerShell 5.1 blocks.

## [1.1.0] - 2026-11-28

### Added
- Built-in BitLocker suspension prompt (`manage-bde -protectors -disable %SystemDrive% -rc 0`), `SetupMode` verification, TPM 2.0 check, and bitwise `-bor 0x40` flag merging.

## [1.0.0] - 2026-11-28

### Added
- Initial release of `scripts/Check-SecureBoot2023.cmd` and `scripts/Update-SecureBoot.cmd`.
