# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Only PowerShell and Windows Terminal published by Microsoft are used: a valid Microsoft Authenticode
  signature, or for Store apps the package with publisher id `8wekyb3d8bbwe`; anything else is ignored with a
  warning. Windows Terminal from the Microsoft Store is found (alias, `where.exe`, package folder).
  PowerShell preview is supported only when no stable PowerShell 7 exists: it warns and asks (default:
  fall back to Windows PowerShell 5.1); new `/AllowPreview` switch skips the question; non-interactive
  runs fall back. Synced from Powershell-sub-components- 1.10.1.

### Fixed
- A run that stops because it is not elevated (`/NonInteractive`, or a declined or timed-out UAC question) now
  writes `logs\Launcher_Debug.log` and prints one `[ABORTED]` line pointing to it, instead of writing no log and
  printing several lines. Synced from Powershell-sub-components- 1.11.1 (launcher block). Needs only the
  signed-in user.
- PowerShell 7 installed from the Microsoft Store (MSIX, under `WindowsApps`) was reported as not
  installed, and the launcher ignored it and ran Windows PowerShell 5.1, because only the MSI path
  `%ProgramFiles%\PowerShell\7\pwsh.exe` was checked. The launcher block now tries the MSI path, the
  Store execution alias, `where.exe` on the alias folder and the Store package folder; the shared
  `Toolkit-DependencyCheck` 1.2.0 also tries `Get-Command pwsh` and `Get-AppxPackage`, and reports where
  PowerShell 7 was found (`MSI`, `PATH`, `Store`). The install advice no longer adds
  `--installer-type wix` (it would add a second copy next to the Store one). Synced from
  Powershell-sub-components- 1.9.2.

### Changed
- Every previously empty `catch` in the tool modules now writes a debug line (function name and error message) to the log in the script folder, so swallowed errors are visible when diagnosing. No change to what the script does or shows.

## [4.4.0] - 2026-12-02

### Added
- **Dependency check at start** (shared `Toolkit-DependencyCheck`): Windows build,
  Administrator, PowerShell version and language mode, required and optional commands, 32-bit
  PowerShell, and whether PowerShell 7 can be installed safely, each with an `Action:`
  line. Nothing is changed when it blocks (exit `1`).
- Each script now has a host-callable `Invoke-SbChecks` (work only) next to its standalone
  `Invoke-SbTool` session, so an all-in-one script or the Event Viewer tool can run the
  audit without the session wrapper. Internal functions carry the `Sb` prefix.

### Changed
- Logging is in the `logs` folder next to the script only (no `%PUBLIC%` or `%TEMP%`
  fallback), very detailed (environment snapshot, commands, errors with stack) and not shown
  in the terminal; the last 20 runs are kept.
- Shared components and launchers synced to Powershell-sub-components- 1.9.0 (elevation
  opens Windows Terminal directly, one window hop fewer).

### Fixed
- **Session output kept at the end of a PowerShell 7 run.** Shared
  `Toolkit-ScrollbackReplay` 1.1.1 (Powershell-sub-components- 1.4.1) is synced into
  `components/shared/` and every launcher. Under PowerShell 7 the no-scroll screen's `Write-Host`
  capture recorded nothing (`.Contains()` on `$PSBoundParameters` cannot be called
  there), so when the run ended and the screen was left, the replay of the session was
  empty and the output disappeared from the window; the crash-safe replay file was
  empty too.

## [4.3.1] - 2026-12-01

Final re-audit: no changes to the Secure Boot checks themselves.

### Fixed
- **Shared launcher (Powershell-sub-components 1.3.6): the exit code survives UAC.** Started
  without Administrator rights, the first window used to end with `0` as soon as the
  elevated window opened. It now waits for the elevated run and ends with its exit code
  (Ctrl+C there gives `1`). After a hand-off to Windows Terminal the code cannot be read
  and `0` is returned; add `/NoWT` when a script needs it.
- **Temporary files after Ctrl+C.** Answering `Y` to "Terminate batch job (Y/N)?" left
  `tk_paused_*` / `tk_replay_*` files in `%TEMP%`; each run now deletes the toolkit's own
  temp files that are more than a day old. `Toolkit-Activity` 1.0.3 waits up to 3 seconds
  for a program stopped by Ctrl+C before deleting its `tk_proc_*` output files.

## [4.3.0] - 2026-12-01

### Fixed
- **BitLocker is turned back on when staging fails.** If `AvailableUpdates` could not be
  written (exit `7`) after the update script had suspended BitLocker, protection stayed
  suspended, indefinitely in suspension mode 2. Nothing was staged, so the suspension has
  no purpose: new `Resume-SbBitLocker` (`Resume-BitLocker`, then
  `Win32_EncryptableVolume.EnableKeyProtectors`, then `manage-bde -protectors -enable`)
  turns it back on, or prints the command when it cannot.
- **Event 1800 counts only after the last start.** The check treated any "reboot required"
  event (TPM-WMI 1800) from the last 14 days as "update staged" (exit `20`), even after the
  PC had restarted. It now looks only at events since `LastBootUpTime`.
- **Legacy BIOS check validates the disk that mbr2gpt converts.** It validated the disk
  that holds Windows, but `mbr2gpt /convert /allowFullOS` (the printed step) converts the
  system disk, the one with the active system partition (Microsoft Learn, MBR2GPT). They
  differ when System Reserved is on another disk; the check now uses the system disk and
  says when the two differ.
- Legacy BIOS check: return codes 8, 9, 10 and 100 have their Microsoft Learn meaning, and
  code 6 (encrypted volume) explains that BitLocker must be suspended first.
- `[Q]` at the BitLocker suspension mode now cancels with exit `6` (cancelled, nothing
  changed), as the README says, instead of `2`.
- Update script reads `ConfidenceLevel` before the older `BucketConfidenceLevel`, and lists
  the same TPM-WMI blocker events (1797 and 1798 added) as the check script.
- OS banner architecture comes from the shared `Toolkit-OsInfo` (native architecture from
  the registry, correct on ARM64).

### Added
- **Pester tests:** `tests/SecureBoot.Tests.ps1` (Pester 5, every call that would read or change the PC
  is mocked) and `tests/Invoke-PesterTests.ps1`, which finds or installs Pester 5 and
  exits with the number of failures. The new `.github/workflows/pester-tests.yml` runs them
  on Windows with Windows PowerShell 5.1 (64-bit and 32-bit) and PowerShell 7.
- README: what every check line means, the events and registry values it reads, the
  Legacy BIOS steps and codes, the web viewer and tests.

### Changed
- **Shared components from Powershell-sub-components 1.3.5:** `tools/launcher-block.cmd`
  (LAUNCHER v1 fixes: an unreadable PowerShell exit code is no longer reported as `0`,
  Ctrl+C maps to exit `1`), `Toolkit-Activity` 1.0.2, `Toolkit-SessionGuards` 1.0.1 and
  `Toolkit-Log` 1.0.1 (transcript works in folders whose name contains `[` or `]`), `Toolkit-BitLockerStatus` 1.1.1 (a volume that is still encrypting is no
  longer reported as Suspended) and `Toolkit-OsInfo` 1.1.1 (ARM64 detection),
  copied unchanged and re-embedded with `node tools/sync-components.mjs` and
  `node tools/sync-launcher.mjs`.

## [4.2.0] - 2026-12-01

### Changed
- **BitLocker suspension has its own typed word, `SUSPEND`.** After `APPLY`, the update
  scripts now ask for `SUSPEND` before they suspend BitLocker on the system drive.
  `SUSPEND` is the standard word for BitLocker suspension in the shared components, and
  until now no tool used it: `APPLY` covered the registry change and the suspension
  together. Anything other than `SUSPEND` cancels with exit `6` and nothing is changed.
- **Warnings use `CONTINUE`, not Y/N.** An unknown power source and an unknown BitLocker
  state now ask for the typed word `CONTINUE`, the same as battery power already did.
  The remaining Y/N questions are factual acknowledgements (recovery key backed up, no
  firmware update queued), not risky steps.
- The `APPLY` prompt no longer sets the "waiting for input" state twice;
  `Read-ToolkitTypedConfirmation` already does it (Toolkit-Confirm 1.0.1).
- README: quick start, "What the update script changes", exit codes `2` and `6` and the
  unattended note describe `SUSPEND` and the new `CONTINUE` prompts. GEMINI.md lists all
  three words. The web viewer's gate simulator mentions `SUSPEND`.

### Added
- README Sources: Microsoft Learn "Security identifiers", used by the web viewer's
  reference list and by the launcher's administrator check.
- `tools/check-shared-drift.mjs` from Powershell-sub-components 1.3.4, run by the
  updated `verify-toolkit.yml`: every shared file must match the shared repository.

### Fixed
- `tools/sync-components.mjs` was missing its "Source of truth" header lines compared
  with the shared repository; copied again unchanged. `.gitattributes` replaced with the
  shared copy (adds the language-bar comment).

## [4.1.0] - 2026-12-01

### Changed
- **Local copies replaced with shared components** (from Powershell-sub-components-
  1.3.2, embedded with `tools/sync-components.mjs`):
  - `Get-SbOsInfo` is now a thin adapter over `Get-ToolkitOsInfo` (Toolkit-OsInfo 1.1.0).
    Windows Server is no longer counted as Windows 11 for the TPM advisory.
  - `Get-SbBitLockerStatus` is now an adapter over the read-only
    `Get-ToolkitBitLockerState` (Toolkit-BitLockerStatus 1.1.0). The four local helpers
    (`New-BitLockerResult`, `Get-BitLockerStatusFromModule`, `-FromCim`,
    `-FromManageBde`) were removed. `manage-bde -status` text is no longer parsed: it is
    translated on non-English Windows and could be misread.
  - `Get-PowerSourceStatus` was removed; the power gate uses `Get-ToolkitPowerSource`
    (Toolkit-PowerSource 1.0.0).
  - The pending-restart gate uses `Get-ToolkitPendingReboot -IncludeFirmware`, which also
    finds CBS `RebootInProgress` / `PackagesPending`, `WinSxS\pending.xml` and a pending
    computer rename, and prints the reason.
  - `Get-RegValueSafe` was removed; every registry read uses `Get-ToolkitRegValue`
    (64-bit registry view).
- **Power gate:** on mains power (or a PC with no battery) it now passes without a
  question. On battery it asks for the standard typed word `CONTINUE` instead of a Y/N
  answer. The Y/N question remains only when the power source cannot be detected.
- BitLocker gate: warns when a PIN, startup key or passphrase protector means someone must
  be at the PC to unlock it at each restart.
- Viewer: script anchors use the current marker (`#===PS1_START===`) and function names,
  the administrator fallback SID reads `S-1-16-12288`, and the BitLocker row describes the
  shared read order.

### Fixed
- A laptop on AC power with a fully charged battery (`Win32_Battery.BatteryStatus` 3 or
  11) was reported as an unknown power state.

### Changed (shared components 1.3.1)
- Shared components refreshed from Powershell-sub-components 1.3.1 and re-embedded with
  `tools/sync-components.mjs`: Toolkit-SafeHelpers 1.1.0 (registry reads use the 64-bit
  view, so a 32-bit PowerShell host sees the real `CurrentVersion` and servicing keys),
  Toolkit-Activity 1.0.1 (79-column status line when the host reports no width),
  Toolkit-Confirm 1.0.1 (title and taskbar show "waiting for input" during the typed
  confirmation), Toolkit-MemoryCheck 1.0.1 (comment wording matched to Microsoft Learn).

## [4.0.0] - 2026-12-01

### Changed (breaking)
- **Scripts moved to the repository root.** `scripts\` and `scripts\compat\` are gone. The four main scripts are now `Check-SecureBoot2023.cmd`, `Check-SecureBoot2023-Compat.cmd`, `Update-SecureBoot.cmd` and `Update-SecureBoot-Compat.cmd` in the root. Main and compat stay separate files.
- **Legacy BIOS (CSM) now exits `3` in the check scripts** (was `1`, which clashed with the shared "error" code) and points to the new Legacy BIOS readiness check.
- **Typed confirmation before any change.** The update scripts now show exactly what they will change and continue only when the operator types `APPLY`. Cancel exits `6`. The BitLocker suspension, registry write and scheduled task now all happen after this confirmation.
- **Logs are written by default** to `logs\` next to the script (or `%PUBLIC%\Documents\SecureBoot2023-Logs`). Use `/NoLog` to turn this off.

### Added
- `legacy-bios\Check-LegacyBios-UefiReadiness.cmd`: read-only check for PCs that boot in Legacy BIOS mode. Checks boot mode, Windows version, system disk layout, runs `mbr2gpt /validate /allowFullOS`, checks BitLocker and lists the steps to UEFI and Secure Boot. Exit `0` ready, `1` error, `2` blocker.
- Running indicator from the shared `Toolkit-Activity` component: window-title heartbeat with elapsed time and percent, taskbar progress, and `WAITING FOR INPUT` while a prompt waits.
- Free-memory warning at start (256 MB minimum, 512 MB recommended). It never blocks.
- `/NonInteractive` on the update scripts now runs the read-only pre-flight checks and stops before any change.
- `components\` source folder with `tools/sync-components.mjs`; CI fails when the code embedded in a `.cmd` differs from `components\`.
- `GEMINI.md` with rules for AI assistants that regenerate docs, images or the web app.
- 32-bit Windows PowerShell 5.1 run in the Windows CI job.

### Fixed
- Legacy BIOS PCs were reported as "UEFI with Secure Boot off" when the `SecureBoot\State` key existed. `PEFirmwareType` is now read first.
- Event and registry wording checked against Microsoft documentation: `ConfidenceLevel` label, event IDs 1797 and 1798 added, event 1800 (restart needed) within 14 days now counts as staged.
- Removed a read of an undocumented `DeviceAttributes` value; firmware details now come from `Win32_BIOS` with a registry fallback.
- Replaced made-up abbreviations in output (3P, OptROM, AV/EDR, Tamper Prot and others) with plain words.
- `manage-bde.exe` and `schtasks.exe` now run through the shared native-command helper with exit-code checks.

### Removed
- Duplicated console-guard and exit-wait code in each script, replaced by the shared session guards, log and scrollback components.

### Earlier unreleased changes included in 4.0.0

### Changed
- **Shared launcher (LAUNCHER v1):** the `.cmd` launcher part of every script is now the shared block from [Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-/tree/main/launcher), byte-identical across all five toolkit repos and kept in sync by `tools/sync-launcher.mjs`. Per-script settings live in `TOOL_*` variables above the block, and a `:TOOL_ADAPTER` section maps the shared `TOOLKIT_*` variables to the names the payload already reads, so the PowerShell payload is unchanged.
- **Standard switches and help:** `/ForcePS5 /NonInteractive /NoWT /NoLog /AllowScroll /?` in every script, forwarded through UAC and Windows Terminal. Unknown switches now print a warning instead of being ignored.
- **Standard exit codes:** `0` OK or warnings, `1` error / not admin / UAC declined / payload marker missing / PowerShell not found, `2` blocked or critical, `3`+ tool-specific.
- **Crash-safe scroll restore:** if PowerShell ends while the no-scroll screen is active, the launcher leaves the alternate screen and reprints the captured output (`TOOLKIT_REPLAY_FILE`) so it can be scrolled and copied.
- **PR check:** new `.github/workflows/verify-toolkit.yml` runs `tools/verify-toolkit.mjs` (ASCII/CRLF, launcher block identical to `tools/launcher-block.cmd`, version agreement, known-bad patterns) and `tools/Test-ToolkitLaunchers.ps1` on Windows (`/?` smoke test, payload and `.ps1` parse under PowerShell 5.1 and 7) on every pull request.
- **Launcher fixes from the review:** admin fallback now uses the real High integrity SID `S-1-16-12288` (was `S-1-5-16-12288`), and the payload marker is now the shared `#===PS1_START===` (was `::___PS_BEGIN___`). All four scripts stay on Windows PowerShell 5.1 (`TOOL_PS5_ONLY=1`) and keep UAC default **No**.
- **Exit codes:** a missing payload marker now exits `1` (was `99`). The audit and enrollment codes `3`-`20` are unchanged. Legacy BIOS / CSM moved to exit `3` in this release.

## [3.1.0] - 2026-11-30

### Added
- **Hardened Administrator Detection (`fltmc.exe` + `whoami /groups`):** Replaced `net session` across all four standalone scripts with `%SYS_DIR%\fltmc.exe` and `%SYS_DIR%\whoami.exe /groups` (`S-1-5-16-12288` High Mandatory Level SID fallback) so privilege detection works reliably even when the Windows Server (`LanmanServer`) service is stopped or disabled.
- **Automatic Windows Terminal Launch:** Replaced the 20-second Windows Terminal prompt with automatic elevated Windows Terminal launch (`wt.exe -w new new-tab --title ... -- cmd.exe /d /c call ...`) across all four scripts when `WT_SESSION` is not already set, protected against relaunch loops via `SB_WT_LAUNCHED=1`, with `;` path escaping and graceful fallback to `conhost.exe`.
- **Automatic `Win32_Battery` Power Source Detection:** Added `Get-PowerSourceStatus` (`Win32_Battery.BatteryStatus`) in both enrollment scripts to detect battery-discharge state (`1`, `4`, `5`) vs. AC/charging (`2`, `6`, `7`, `8`, `9`) or desktop systems before the operator AC/UPS power confirmation prompt.
- **BitLocker Suspension Mode Choice (`-rc 2` vs. `-rc 0`):** Both enrollment scripts now offer **`[1]` 2 reboot cycles (`-RebootCount 2` / `DisableCount = 2` / `-rc 2` — Recommended; auto-resumes)** alongside **`[2]` indefinite (`-RebootCount 0` / `DisableCount = 0` / `-rc 0`)** after recovery key backup verification, and dynamically tailor post-staging BitLocker instructions to the chosen mode.
- **250 ms Key-Flushed `ENTER` / `ESC` Exit Wait:** Added `Wait-ExitConfirmation` in each script's `finally` block (auto-skipped when stdin is redirected) to flush buffered keypresses for 250 ms and wait explicitly for `ENTER` or `ESC`, eliminating accidental premature window dismissal and duplicate `pause` prompts.
- **Inline `UEFICA2023Error` Decoder in Audit Scripts:** Added `Get-SecureBootErrorDescription` to both `Check-SecureBoot2023.cmd` and `Check-SecureBoot2023-Compat.cmd` so non-zero servicing errors are explained immediately during read-only audits.

### Changed
- **Modular Refactoring & Flattened Nesting (All 4 Scripts):** Decomposed monolithic audit and enrollment orchestrators into focused single-responsibility helper functions (`Get-BitLockerStatusFromModule`, `Get-BitLockerStatusFromCim`, `Get-BitLockerStatusFromManageBde`, `Get-UefiCertInventory`, `Show-TpmReadiness*`, `Show-CertInventory`, `Invoke-ServicingAndEventAudit*`, `Show-EndpointSecurity*`, `Show-AuditVerdictAndWarnings*`, `Test-UefiAndComplianceGate*`, `Test-TaskAndPayloadGate*`, `Test-PendingRebootAndFirmwareGate`, `Select-DeploymentMode`, `Invoke-BitLockerSafetyGate*`, `Invoke-PowerSourceGate`, `Invoke-AvailableUpdatesStaging*`), flattened deep nesting via guard clauses, and removed unused dead properties (`EditionId`, unused `OsFamily`) while preserving pure single-file standalone portability and zero disk/temp file writes.
- **Reordered All Read-Only Enrollment Pre-Flight Gates Before BitLocker Suspension (Checks 1–5):** Moved UEFI Secure Boot / `SetupMode` / already-compliant skip, task & `.bin` payload verification, pending OS/BIOS restart check, Deployment Mode selection, and `Win32_Battery` AC power verification ahead of BitLocker suspension (Check 6/7) so blocked, already-compliant, battery-aborted, or operator-cancelled runs never unnecessarily suspend BitLocker.
- **Hardened Literal-Path Quoting & Quiet Module Imports:** Switched UAC and Windows Terminal relaunchers from `Split-Path -Parent` to `[System.IO.Path]::GetDirectoryName(...)` with `cmd.exe /d /c call`, qualified `%SYS_DIR%\where.exe`, added `DisableDelayedExpansion` explicitly to CMD headers, switched registry/path lookups to `-LiteralPath`, and silenced module import verbosity (`-DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue`).

### Fixed
- **Fixed WOW64 `Sysnative` Path Bug Inside 64-Bit PowerShell:** Replaced `Join-Path $env:SYS_DIR ...` inside PowerShell relaunchers and payloads (`cmd.exe`, `WinCsFlags.exe`, `manage-bde.exe`, `schtasks.exe`) with `Join-Path ([Environment]::SystemDirectory) ...` because `%WINDIR%\Sysnative` does not exist inside a native 64-bit PowerShell process launched from a 32-bit WOW64 caller.
- **Fixed Unparenthesized `Write-Host` Concatenation Bug in Compat Scripts:** Fixed `Write-Host '[UNSUPPORTED OS] ... (' + $os.FullBuild + ')...'` in both `scripts/compat/Check-SecureBoot2023-Compat.cmd` and `scripts/compat/Update-SecureBoot-Compat.cmd` (which previously printed literal `+` tokens on pre-Windows 10 builds).
- **Fixed `Win32_EncryptableVolume` CIM `ReturnValue` Validation:** Added explicit `ReturnValue -eq 0` checks on `GetProtectionStatus` and `GetConversionStatus` CIM method results across all four scripts so a failed WMI/CIM call can never misread a default `0` as `Protection Off`.
- **Prevented `List[string]` Pipeline Unrolling Under `Set-StrictMode -Version 2.0`:** Preserved empty and single-element third-party AV/EDR lists via unary comma return (`return ,$avList`) and safe `@($AvList | ...)` wrapping so `.Count` never throws `PropertyNotFoundException`.
- **Preserved Unsigned `[uint32]` Passthrough in `ConvertTo-UInt32Safe`:** Added direct `$Value -is [uint32]` fast path before signed `[int]` conversion.

## [3.0.0] - 2026-11-30

### Added
- **Separated Two-Track Standalone Architecture:**
  - **Main Standalone (`scripts/Check-SecureBoot2023.cmd` & `scripts/Update-SecureBoot.cmd`):** Dedicated to **Windows 11 `25H2`, `26H2`, and newer** (`Build 26200+`, `x64` / `ARM64`) using streamlined modern APIs only, with live read-only `WinCsFlags.exe /query --key F33E0C8E002` inspection in the audit script.
  - **Compatibility Standalone (`scripts/compat/Check-SecureBoot2023-Compat.cmd` & `scripts/compat/Update-SecureBoot-Compat.cmd`):** Dedicated to **Windows 10 (`1507`–`22H2` / LTSC / ESU) and Windows 11 (`21H2`–`24H2`)** (`Builds 10240–26199`, `x86` / `x64` / `ARM64`) with full layered official-API fallbacks (`ReleaseId`/`1507`, `UEFISecureBootEnabled`/`PEFirmwareType`, `Win32_Tpm` CIM fallback, `schtasks.exe`, `manage-bde.exe`, `HARDWARE\DESCRIPTION\System\BIOS`, Defender registry fallback, and legacy `conhost.exe`).
- **OS Track Boundary Guard (Exit Code `11`):** Both tracks validate `CurrentBuildNumber` at startup and exit cleanly with code `11` and the exact path to the matching track if launched on the opposite OS generation.
- **Enterprise Policy & Staged State Notices:** Both enrollment scripts now report active `AvailableUpdatesPolicy` (GPO/MDM) and any already-staged pending additive flags before writing `AvailableUpdates`.

### Fixed
- **Fixed `Win32_EncryptableVolume.DisableKeyProtectors` CIM Parameter Bug:** Replaced the invalid `RebootCount` argument with the official Microsoft Learn MOF parameter name **`DisableCount`** (`@{ DisableCount = [uint32]0 }`) so BitLocker / Windows Home Device Encryption CIM suspension works reliably across all editions and locales.
- **Fixed `Win32_EncryptableVolume.ConversionStatus` Crash Under `Set-StrictMode -Version 2.0`:** Replaced direct `$encVol.ConversionStatus` property access with official CIM method calls (`Invoke-CimMethod -MethodName 'GetProtectionStatus'` and `'GetConversionStatus'`), and added `$kpRes.ReturnValue -eq 0` validation for `GetKeyProtectors`.
- **Fixed `UEFICA2023Status = 'PendingReboot'` Detection:** Both audit scripts now treat `PendingReboot` alongside `InProgress` and pending additive bits as `UPDATE STAGED` (`Exit 20`).
- **Fixed Boot Manager Readiness False Positive:** Removed the unsafe `($has2023 -and $kek2023)` fallback in audit readiness logic so devices with OEM-provisioned 2023 DB/KEK but an un-updated Boot Manager (`0x0100` not applied) are no longer falsely marked `FULLY READY`.
- **Fixed Stale Historical `Microsoft-Windows-TPM-WMI` Error Alerts:** Blocker events (`1032`, `1795`, `1796`, `1802`, `1803`) older than a newer `Event ID 1808` completion event (or on already-compliant devices) are now displayed as superseded historical events instead of generating false remediation steps.
- **Hardened `Get-SecureBootUEFI` `.Bytes` Length Checks:** Guarded `SetupMode`, `db`, and `KEK` byte arrays against null/empty returns under `Set-StrictMode -Version 2.0`.

## [2.0.0] - 2026-11-29

### Added
- Full **Windows 10 (`1507`–`22H2` / LTSC / ESU) and Windows 11 (`21H2`–`24H2`, `25H2`, `26H2`)** compatibility across all builds and x86/x64/ARM64 editions, with OS family, edition, `DisplayVersion`/`ReleaseId`, build/UBR, and architecture telemetry, and zero removed/deprecated Windows APIs (`wmic.exe`, PowerShell 2.0, `VBScript`/`MSHTA.exe`, `Get-WmiObject`).
- Layered official-API compatibility fallbacks: Secure Boot state (`Confirm-SecureBootUEFI` -> `SecureBoot\State\UEFISecureBootEnabled` -> `PEFirmwareType`), TPM (`Get-Tpm` -> `Win32_Tpm` CIM), BitLocker/Device Encryption (`Get-BitLockerVolume` -> `Win32_EncryptableVolume` -> `manage-bde`), scheduled tasks (`Get-ScheduledTask`/`Start-ScheduledTask` -> `schtasks.exe`), OEM BIOS telemetry (`DeviceAttributes` -> `Win32_BIOS` -> `HKLM\HARDWARE\DESCRIPTION\System\BIOS`), OS version (`DisplayVersion` -> `ReleaseId` -> `[Environment]::OSVersion`), and console host (`WT_SESSION` -> legacy `conhost.exe`).
- True single-process pure ASCII CRLF `.cmd` + Windows PowerShell 5.1 (`Set-StrictMode -Version 2.0`) polyglot architecture in both scripts (zero temporary `.ps1` files).
- Session-only console safety restored in `try/finally` with zero registry or power-plan modifications: Win32 `SetThreadExecutionState` anti-sleep guard, Win32 `SetConsoleMode` QuickEdit anti-pause, optional 20-second Windows Terminal switch prompt (default `No`), and PowerShell 5.1-safe `OSC 9;4` progress reporting.
- Complete 2023 Secure Boot certificate, policy, and firmware telemetry auditing: `Microsoft Corporation UEFI CA 2011`, `Microsoft UEFI CA 2023`, `Microsoft Option ROM UEFI CA 2023`, authoritative `WindowsUEFICA2023Capable` (`0`/`1`/`2`), `AvailableUpdatesPolicy`, `BucketConfidenceLevel` / `BucketId`, `DeviceAttributes` OEM BIOS version/date, `WinCsFlags.exe` presence, `UEFICA2023ErrorEvent`, `MicrosoftUpdateManagedOptIn`, and decoded `AvailableUpdates` bitmask inspection (including warnings for irreversible DBX revocation flags).
- Accurate TPM specification version detection (`TPM 1.2` vs. `TPM 2.0`) via `Win32_Tpm.SpecVersion`, separating UEFI Secure Boot blockers from Windows 11 TPM advisories on Windows 10 devices.
- Interactive additive-only deployment mode selector: **Mode 1 (`0x5944` Full 2023 CA + KEK + 2023 Boot Manager)** and **Mode 2 (`0x0040` DB Only)**, explicitly never setting irreversible DBX revocation flags (`0x0002`, `0x0080`, `0x0200`, `0x0400`).
- Pre-flight BitLocker Recovery Key backup confirmation and same-reboot OEM BIOS/UEFI firmware update guard (including `Win32_PnPEntity` Firmware pending-restart check).

### Changed
- Replaced multi-process caret-escaped `powershell.exe -Command` invocations with single-process in-memory scriptblock execution and safe `[char]34` path quoting during UAC/Windows Terminal relaunches.
- Improved `SecureBootUpdates` payload verification to confirm non-DBX 2023 CA `.bin` payloads are staged rather than matching legacy `dbxupdate.bin` alone.
- Updated `.gitignore` to exclude local scratch directories, notes, and image assets from version control.

### Fixed
- Fixed audit exit code preservation after `pause` (`AUDIT_EXIT` cleanly returned via `exit /b %AUDIT_EXIT%`).
- Fixed `Microsoft-Windows-TPM-WMI` event log query bug where Event ID `1801` could mask firmware errors `1795`/`1796`; status events (`1801`, `1808`) and blocker/error events (`1032`, `1795`, `1796`, `1802`, `1803`) are queried independently.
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
