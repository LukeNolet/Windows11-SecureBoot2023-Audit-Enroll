# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2026-11-29

### Added
- Full **Windows 10 and Windows 11** compatibility across x86, x64, and ARM64 editions, with OS family, edition, `DisplayVersion`/`ReleaseId`, build/UBR, and architecture telemetry.
- True single-process pure ASCII CRLF `.cmd` + Windows PowerShell 5.1 (`Set-StrictMode -Version 2.0`) polyglot architecture in both `scripts/Check-SecureBoot2023.cmd` and `scripts/Update-SecureBoot.cmd` (zero temporary `.ps1` files).
- Session-only console safety restored in `try/finally` with zero registry or power-plan modifications: Win32 `SetThreadExecutionState` anti-sleep guard, Win32 `SetConsoleMode` QuickEdit anti-pause, optional 20-second Windows Terminal switch prompt (default `No`), and PowerShell 5.1-safe `OSC 9;4` progress reporting.
- Complete 2023 Secure Boot certificate and Boot Manager auditing: `Microsoft Corporation UEFI CA 2011`, `Microsoft UEFI CA 2023`, `Microsoft Option ROM UEFI CA 2023`, `WindowsUEFICA2023Capable` (`0`/`1`/`2`), `UEFICA2023ErrorEvent`, `MicrosoftUpdateManagedOptIn`, and decoded `AvailableUpdates` bitmask inspection (including warnings for irreversible DBX revocation flags).
- Accurate TPM specification version detection (`TPM 1.2` vs. `TPM 2.0`) via `Win32_Tpm.SpecVersion`, separating UEFI Secure Boot blockers from Windows 11 TPM advisories on Windows 10 devices.
- Locale-independent BitLocker and Windows Home Device Encryption status/suspension checks (`Get-BitLockerVolume` -> `Win32_EncryptableVolume` -> `manage-bde` fallback) plus Recovery Password protector verification.
- Interactive additive-only deployment mode selector in `scripts/Update-SecureBoot.cmd`: **Mode 1 (`0x5944` Full 2023 CA + KEK + 2023 Boot Manager)** and **Mode 2 (`0x0040` DB Only)**, explicitly never setting irreversible DBX revocation flags (`0x0002`, `0x0080`, `0x0200`, `0x0400`).
- Pre-flight BitLocker Recovery Key backup confirmation and same-reboot OEM BIOS/UEFI firmware update guard (including `Win32_PnPEntity` Firmware pending-restart check).

### Changed
- Replaced multi-process caret-escaped `powershell.exe -Command` invocations with single-process in-memory scriptblock execution and safe `[char]34` path quoting during UAC/Windows Terminal relaunches.
- Improved `SecureBootUpdates` payload verification in `scripts/Update-SecureBoot.cmd` to confirm non-DBX 2023 CA `.bin` payloads are staged rather than matching legacy `dbxupdate.bin` alone.
- Updated `README.md` with Windows 10 & Windows 11 requirements, 2026 certificate expiration milestones, `AvailableUpdates` bitmask reference, complete exit code matrix, updated Mermaid flowchart, and verified Microsoft Learn references.
- Updated `.gitignore` to exclude local handoff/scratch artifacts so workspace instruction files are never committed.

### Fixed
- Fixed `scripts/Check-SecureBoot2023.cmd` losing its audit exit code after `pause` (`AUDIT_EXIT` is now cleanly returned via `exit /b %AUDIT_EXIT%`).
- Fixed `Microsoft-Windows-TPM-WMI` event log query bug where Event ID `1801` could mask firmware errors `1795`/`1796`; status events (`1801`, `1808`) and blocker/error events (`1032`, `1795`, `1796`, `1802`, `1803`) are now queried independently.
- Fixed `Update-SecureBoot.cmd` skip logic for 2023-native devices and partial 2023 enrollments (DB enrolled but KEK 2023 or 2023 Boot Manager still pending).
- Removed unused `EnableDelayedExpansion` in CMD headers to prevent path corruption when script folders contain `!`.
- Replaced `timeout /t 10 /nobreak` with a `Start-Sleep` loop so non-interactive/redirected stdin sessions do not error.
- Guarded `SecurityCenter2` and CIM single-instance queries against `$null` under `Set-StrictMode -Version 2.0`, and used unsigned 32-bit (`[uint32]`) conversions for `AvailableUpdates` bitmask math.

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
