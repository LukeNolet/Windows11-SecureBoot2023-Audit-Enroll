# Windows 10 & Windows 11 UEFI Secure Boot 2023 Verification & Enrollment

![OS](https://img.shields.io/badge/OS-Windows%2010%20%7C%2011%20%7C%20All%20Builds%201507--26H2-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20StrictMode%202.0-5391FE?logo=powershell)
![Encoding](https://img.shields.io/badge/Encoding-ASCII%20CRLF-2EA44F)
![Release](https://img.shields.io/badge/Release-v2.0.0-blue)

A standalone, two-script pure ASCII CRLF Windows Command Script (`.cmd`) and Windows PowerShell 5.1 (`Set-StrictMode -Version 2.0`) polyglot toolkit with layered OS compatibility fallbacks for auditing Unified Extensible Firmware Interface (UEFI) Secure Boot 2023 certificate readiness across **all UEFI-booted builds of Windows 10 (`1507`–`22H2` / LTSC / ESU) and Windows 11 (`21H2`–`26H2`)**, and safely staging additive **2023 Secure Boot CA, KEK, and Boot Manager** updates without triggering BitLocker `PCR[7]` recovery prompts or applying irreversible DBX revocations.

---

## Why This Matters (2026 Certificate Expiration Milestones)

Microsoft's original 2011 Secure Boot certificates expire in two waves:

| Expiring 2011 Certificate | UEFI Store | Expiration | 2023 Replacement Certificate(s) |
| :--- | :--- | :--- | :--- |
| `Microsoft Corporation KEK CA 2011` | `KEK` | June 2026 | `Microsoft Corporation KEK 2K CA 2023` |
| `Microsoft Corporation UEFI CA 2011` | `db` | June 2026 | `Microsoft UEFI CA 2023` & `Microsoft Option ROM UEFI CA 2023` |
| `Microsoft Windows Production PCA 2011` | `db` | October 2026 | `Windows UEFI CA 2023` |

---

## Key Capabilities

* **True Single-Process `.cmd` + PowerShell 5.1 Polyglots (Zero Temp Files):** Both scripts execute their embedded PowerShell 5.1 payload directly in memory (`Set-StrictMode -Version 2.0`), with zero deprecated APIs (no `wmic.exe`, no `Get-WmiObject`, no PowerShell 2.0, no `VBScript`/`MSHTA.exe`, and no PowerShell 7-only syntax).
* **Session-Only Console Safety (Restored in `try/finally`):** Zero registry or power-plan modifications. Uses Win32 `SetThreadExecutionState` (anti-sleep), Win32 `SetConsoleMode` (`ENABLE_EXTENDED_FLAGS` without `ENABLE_QUICK_EDIT_MODE` to prevent accidental click-pause), an optional 20-second Windows Terminal switch prompt (default `No`), and PowerShell 5.1-safe `OSC 9;4` progress indicators when inside Windows Terminal.
* **Prompted UAC Elevation (`Sysnative`-Aware):** Verifies `net session` and prompts `[Y/N]` (60-second timeout defaulting to `No`) before elevating native 64-bit `cmd.exe` / PowerShell 5.1 (works on x64, ARM64, and 32-bit x86 Windows 10).
* **Full Windows 10 & Windows 11 Compatibility:** Detects OS family, edition, `DisplayVersion`/`ReleaseId`, build/UBR, and architecture; accurately distinguishes **TPM 1.2 vs. TPM 2.0** via `Win32_Tpm.SpecVersion`; and uses **locale-independent BitLocker / Windows Home Device Encryption** queries (`Get-BitLockerVolume` -> `Win32_EncryptableVolume` -> `manage-bde`).
* **Comprehensive Read-Only Audit (`scripts/Check-SecureBoot2023.cmd`):** Audits UEFI mode, Secure Boot enablement, `SetupMode == 0`, TPM version/readiness, OEM BIOS/UEFI firmware version/date (`DeviceAttributes` / `Win32_BIOS`), all 2011 & 2023 `db` and `KEK` certificates, authoritative `WindowsUEFICA2023Capable` (`0`/`1`/`2`) boot manager state, `UEFICA2023Status`, decoded `AvailableUpdates` and GPO/Intune `AvailableUpdatesPolicy` bitmasks, `HighConfidenceOptOut`, `MicrosoftUpdateManagedOptIn`, Controlled Feature Rollout `BucketConfidenceLevel` / `BucketId`, `\Microsoft\Windows\PI\Secure-Boot-Update` task, `WinCsFlags.exe` presence, separate `Microsoft-Windows-TPM-WMI` status (`1801`/`1808`) and blocker (`1032`/`1795`/`1796`/`1802`/`1803`) events, third-party endpoint security / Defender Tamper Protection, and BitLocker / Recovery Password protector presence — returning accurate exit codes (`0 / 1 / 3 / 4 / 10 / 20`).
* **Safe Additive Update Orchestration (`scripts/Update-SecureBoot.cmd`):** Verifies BitLocker Recovery Key backup confirmation and offers indefinite suspension (`-RebootCount 0`), blocks same-reboot OEM BIOS/UEFI firmware conflicts, honors authoritative `WindowsUEFICA2023Capable = 2` completion checking, lets the operator choose **Mode 1 (`0x5944` Full 2023 CA + KEK + Boot Manager)** or **Mode 2 (`0x0040` DB Only)** while **never setting irreversible DBX revocation flags**, merges bits safely via `-bor`, triggers `\Microsoft\Windows\PI\Secure-Boot-Update`, and decodes `UEFICA2023Error` codes alongside `AvailableUpdatesPolicy` and `BucketConfidenceLevel`.

---

## Supported Windows 10 & Windows 11 Versions (All Builds)

| OS Family | Supported Versions | OS Build Range | Editions & Architectures | Audit (`Check`) | Enrollment (`Update`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Windows 10** | `1507`, `1511`, `1607` (LTSB 2016), `1703`, `1709`, `1803`, `1809` (LTSC 2019), `1903`, `1909`, `2004`, `20H2`, `21H1`, `21H2` (LTSC 2021), `22H2` (+ ESU) | `10240` – `19045+` | Home, Pro, Enterprise, Education, IoT / LTSC (`x86`, `x64`, `ARM64`) | **All UEFI builds** | Supported on builds with `\Microsoft\Windows\PI\Secure-Boot-Update` & `SecureBootUpdates\*.bin` (e.g., patched `22H2` / ESU / LTSC `2019`/`2021`); Mode 2 (`0x0040`) provided as legacy fallback |
| **Windows 11** | `21H2`, `22H2`, `23H2`, `24H2`, **`25H2`**, **`26H2`** | `22000` – `26xxx+` | Home, Pro, Enterprise, Education, IoT / LTSC (`x64`, `ARM64`) | **All UEFI builds** | **Full support** — Mode 1 (`0x5944`) & Mode 2 (`0x0040`), zero removed/deprecated APIs |

* **Windows 11 25H2 & 26H2 Compliance:** Uses zero removed or deprecated components (`wmic.exe`, Windows PowerShell 2.0, `VBScript`/`MSHTA.exe`, and `Get-WmiObject` are completely absent), inspects modern `SecureBoot\Servicing` policy and telemetry keys (`AvailableUpdatesPolicy`, `BucketConfidenceLevel`, `DeviceAttributes`), and reports `WinCsFlags.exe` availability on modern builds.
* **Runtime & Firmware:** Built-in Windows PowerShell 5.1 and `cmd.exe` (no external modules or internet access required). Requires UEFI Native mode (non-Legacy/CSM), Secure Boot Enabled, and `SetupMode = 0` (User/Deployed Mode).

---

## Compatibility Fallback Layers (All Builds)

Both scripts implement tiered, official-API fallback chains so older Windows 10 builds, Windows Home editions, non-English locales, and minimal/hardened images degrade gracefully without crashing:

| Capability | Layer 1 (Primary) | Layer 2 (Fallback) | Layer 3 / Safe Degradation |
| :--- | :--- | :--- | :--- |
| **OS Version & Build** | `CurrentVersion\DisplayVersion` (Win10 `20H2+` / Win11) | `CurrentVersion\ReleaseId` (Win10 `1507`–`2004`) | `[Environment]::OSVersion.Version.Build` + build-to-family normalization (`>= 22000` = Windows 11) |
| **Secure Boot State** | `Confirm-SecureBootUEFI` (`SecureBoot` module) | `HKLM\...\SecureBoot\State\UEFISecureBootEnabled` | `HKLM\...\Control\PEFirmwareType` (`2` = UEFI) -> Legacy BIOS blocker (`Exit 1`/`3`) |
| **TPM 1.2 vs. TPM 2.0** | `Get-Tpm` + `Win32_Tpm.SpecVersion` (CIM) | `Win32_Tpm` (`IsEnabled/IsActivated_InitialValue`) | Advisory only (never mislabels TPM 1.2 as 2.0 or blocks Windows 10 Secure Boot updates) |
| **BitLocker / Device Encryption** | `Get-BitLockerVolume` / `Suspend-BitLocker -RebootCount 0` | `Win32_EncryptableVolume` CIM (locale-independent, supports Windows Home) | `%SYS_DIR%\manage-bde.exe` (`-status` / `-protectors -disable -rc 0`) -> Safe `Unknown` operator gate |
| **Scheduled Task (`Secure-Boot-Update`)** | `Get-ScheduledTask` / `Start-ScheduledTask` | `%SYS_DIR%\schtasks.exe` (`/query /fo LIST` / `/run`) | Clear remediation message instructing cumulative/ESU update installation (`Exit 9`) |
| **OEM BIOS / UEFI Firmware Info** | `SecureBoot\Servicing\DeviceAttributes` | `Win32_BIOS` CIM (`SMBIOSBIOSVersion` / `ReleaseDate`) | `HKLM\HARDWARE\DESCRIPTION\System\BIOS` (`BIOSVersion` / `BIOSReleaseDate`) |
| **Defender Tamper Protection** | `Get-MpComputerStatus` (`.IsTamperProtected`) | `HKLM\SOFTWARE\Microsoft\Windows Defender\Features\TamperProtection` | Graceful `Off / Not Enforced` report on older builds |
| **Boot Manager Readiness** | Authoritative `WindowsUEFICA2023Capable` (`0`/`1`/`2`) | `UEFICA2023Status` + direct UEFI `db`/`KEK` checks (older Win10 builds) | Never skips `0x0100` when `WindowsUEFICA2023Capable < 2` |
| **Console Host & Progress** | Windows Terminal (`WT_SESSION` + `OSC 9;4` + 20s `wt.exe` prompt) | Legacy `conhost.exe` (suppresses `OSC 9;4` escapes & skips `wt.exe` prompt) | Win32 `SetThreadExecutionState` / `SetConsoleMode` degrade gracefully if redirected/headless |
| **64-bit Path Resolution** | `%WINDIR%\Sysnative` when launched under 32-bit WOW64 | `%WINDIR%\System32` on native x64, ARM64, and 32-bit x86 Windows 10 | Safe `[char]34` quoting for paths with spaces, `&`, `!`, `(`, `)`, and `;` |

---

## Quick Start

1. Copy the `scripts/` folder to a local folder or removable USB drive.
2. Run `scripts\Check-SecureBoot2023.cmd` and approve the `[Y/N]` UAC elevation prompt.
3. If the audit reports **ACTION NEEDED** or **PARTIAL 2023 ENROLLMENT**, verify that:
   * Your 48-digit BitLocker Recovery Key is backed up (Entra ID, Active Directory, Microsoft Account, or offline copy).
   * No OEM BIOS/UEFI firmware update is pending for the next reboot (always apply OEM BIOS updates on a separate reboot first).
   * The device is connected to reliable AC power / UPS.
4. Run `scripts\Update-SecureBoot.cmd`, approve BitLocker suspension (`Y`), confirm no pending BIOS update (`Y`), select **Mode 1 (`0x5944` - Recommended)** or **Mode 2 (`0x0040` - DB Only)**, and confirm AC power (`Y`).
5. Perform a **full Restart** (not Fast Startup Shutdown). Up to **two full restarts** may be required on some OEM firmware to commit KEK, DB, and the 2023-signed Windows Boot Manager.
6. Re-run `scripts\Check-SecureBoot2023.cmd` to confirm `FULLY READY`, then re-enable BitLocker:
   ```cmd
   manage-bde -protectors -enable %SystemDrive%
   ```

---

## `AvailableUpdates` Bitmask Reference

Located at `HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot\AvailableUpdates` (`REG_DWORD`):

| Bit / Value | Category | Purpose | Set by `Update-SecureBoot.cmd`? |
| :--- | :--- | :--- | :--- |
| **`0x0004`** | Additive | Enroll `Microsoft Corporation KEK 2K CA 2023` (OEM PK-signed) | Yes (Mode 1) |
| **`0x0040`** | Additive | Enroll `Windows UEFI CA 2023` into UEFI `db` | Yes (Mode 1 & Mode 2) |
| **`0x0100`** | Additive | Apply Windows Boot Manager signed by `Windows UEFI CA 2023` | Yes (Mode 1) |
| **`0x0800`** | Additive | Enroll `Microsoft Option ROM UEFI CA 2023` into UEFI `db` | Yes (Mode 1, conditional) |
| **`0x1000`** | Additive | Enroll `Microsoft UEFI CA 2023` into UEFI `db` | Yes (Mode 1, conditional) |
| **`0x4000`** | Modifier | Apply `0x0800`/`0x1000` only if 2011 3rd-party UEFI CA is present (stays set after completion) | Yes (Mode 1) |
| **`0x5944`** | Combined | Microsoft recommended additive bundle (`0x4000 \| 0x1000 \| 0x0800 \| 0x0100 \| 0x0040 \| 0x0004`) | **Yes (Mode 1 default)** |
| **`0x0002` / `0x0080` / `0x0200` / `0x0400`** | **Revocation (Irreversible)** | DBX revocation (`CVE-2023-24932`), PCA 2011 revocation, SVN anti-rollback, SBAT | **NEVER** (audited & warned only) |

> **CRITICAL SAFETY GUARDRAIL:** Never apply DBX revocations (`0x0002`, `0x0080`, `0x0200`, `0x0400`) until confirming `Windows UEFI CA 2023` is enrolled, the 2023-signed Boot Manager is active (`WindowsUEFICA2023Capable = 2`), and all recovery/boot/PXE media has been rebuilt. Revocations are irreversible while Secure Boot is enabled.

---

## Script Architecture & Pre-Flight Gates

| Script | Stages / Checks | Key APIs & Targets | Safety & Failure Behavior |
| :--- | :--- | :--- | :--- |
| **`scripts/Check-SecureBoot2023.cmd`** | `Stage 0` & `Checks 1–8` | `net session`, `Confirm-SecureBootUEFI`, `Get-SecureBootUEFI` (`db`, `KEK`, `SetupMode`), `Get-Tpm` + `Win32_Tpm`, `SecureBoot\Servicing` (`WindowsUEFICA2023Capable`, `UEFICA2023Status`, `AvailableUpdatesPolicy`, `BucketConfidenceLevel`, `DeviceAttributes`, `UEFICA2023Error`, `UEFICA2023ErrorEvent`), `WinCsFlags.exe`, `TPM-WMI` (`1032/1795/1796/1801/1802/1803/1808`), `SecurityCenter2`, `Win32_EncryptableVolume` | Read-only audit; preserves exact exit codes (`0`, `1`, `3`, `4`, `10`, `20`); restores console/sleep guards in `finally`. |
| **`scripts/Update-SecureBoot.cmd`** | `Stage 0` & `Checks 1–7` | `Get-BitLockerVolume` / `Win32_EncryptableVolume` / `manage-bde -protectors -disable -rc 0`, `SetupMode == 0`, `SecureBootUpdates\*.bin`, pending OS & firmware capsule checks, `AvailableUpdates` (`-bor 0x5944` or `-bor 0x0040`), `Start-ScheduledTask` / `schtasks` | Requires Recovery Key backup confirmation, BitLocker suspension, no same-reboot BIOS flash, additive-only mode choice, and AC power confirmation; decodes `UEFICA2023Error` HRESULT/NTSTATUS codes. |

---

## Prompt Timeouts & Exit Codes

| Prompt / Condition | Timeout | Default | Exit Code / Behavior |
| :--- | :--- | :--- | :--- |
| **UAC Elevation Prompt (Both Scripts)** | `60s` | `No` | Aborts cleanly with exit code `1` if declined or timed out. |
| **Windows Terminal Switch Prompt (Both Scripts)** | `20s` | `No` | Shown only when `wt.exe` is installed and `$env:WT_SESSION` is empty; stays in current host on `N` or timeout. |
| **BitLocker Recovery Key & Suspension (`Update-SecureBoot.cmd`)** | Interactive | None | Verifies backup confirmation, suspends via `Suspend-BitLocker` / `manage-bde -rc 0` / `Win32_EncryptableVolume`, and re-verifies status; aborts with exit code `2` on decline/failure. |
| **Same-Reboot BIOS Update Guard (`Update-SecureBoot.cmd`)** | Interactive | None | Blocks if OS or firmware restart is pending or if an OEM BIOS flash is queued; exits `5`. |
| **Deployment Mode (`Update-SecureBoot.cmd`)** | Interactive | None | `1` = `0x5944` (Full additive 2023 rollout); `2` = `0x0040` (DB only); `Q` aborts with exit code `6`. |
| **AC Power Verification (`Update-SecureBoot.cmd`)** | Interactive | None | `Y` proceeds to registry staging; `N` aborts with exit code `6`. |

### Exit Code Reference

| Exit Code | `Check-SecureBoot2023.cmd` | `Update-SecureBoot.cmd` |
| :--- | :--- | :--- |
| **`0`** | Fully Ready (2023 DB, KEK 2023 & 2023 Boot Manager active) | Completed staging (or already fully compliant / skipped) |
| **`1`** | UAC declined/failed or Legacy BIOS / CSM mode | UAC elevation declined, timed out, or failed |
| **`2`** | — | BitLocker backup/suspension declined or failed |
| **`3`** | Error reading UEFI `db` variable | Secure Boot unsupported / Legacy BIOS / CSM mode |
| **`4`** | Hardware/firmware blocker (Secure Boot disabled or `SetupMode = 1`) | Secure Boot disabled in UEFI firmware |
| **`5`** | — | Pending OS reboot or OEM BIOS/UEFI firmware update conflict |
| **`6`** | — | Cancelled at mode selection or AC power confirmation |
| **`7`** | — | Registry write blocked (ACL or endpoint security Tamper Protection) |
| **`8`** | — | UEFI firmware in `SetupMode = 1` (restore factory keys first) |
| **`9`** | — | Missing `Secure-Boot-Update` task or 2023 CA `.bin` payloads |
| **`10`** | Action Needed (missing `Windows UEFI CA 2023` or partial 2023 rollout) | — |
| **`12`** | — | `\Microsoft\Windows\PI\Secure-Boot-Update` task is disabled |
| **`20`** | Update Staged / Reboot Required to commit queued flags | — |

---

## Execution Flow

```mermaid
flowchart TD
    A["Launch Check-SecureBoot2023.cmd"] --> B{"Is Admin?<br/>(net session)"}
    B -- "No" --> C["Prompt: Elevate via UAC? [Y/N]<br/>(60s timeout, default No)"]
    C -- "N / Timeout" --> Z1["Abort Cleanly (Exit 1)"]
    C -- "Y" --> D["Relaunch 64-bit Elevated (%WINDIR%\Sysnative)"]
    B -- "Yes" --> WT{"In Windows Terminal?<br/>(WT_SESSION & wt.exe)"}
    D --> WT
    WT -- "No & wt.exe found" --> WTP["Prompt: Switch to Windows Terminal? [Y/N]<br/>(20s timeout, default No)"]
    WTP -- "Y" --> WTR["Relaunch in Windows Terminal"]
    WTP -- "N / Timeout" --> E["Single-Process PS 5.1 Audit (Checks 1-8)<br/>OS/Build, UEFI, SetupMode, TPM 1.2/2.0,<br/>2011/2023 DB & KEK, Capable, TPM-WMI, BitLocker"]
    WT -- "Yes / No wt.exe" --> E
    E -- "Exit 0" --> F["Fully Ready (2023 DB + KEK + BootMgr)"]
    E -- "Exit 10 / 20" --> G["Display BitLocker PCR[7] & Recovery Key Warning<br/>(Operator Runs Update-SecureBoot.cmd Separately)"]
    G --> H["Launch Update-SecureBoot.cmd<br/>Check 1/7: Recovery Key Confirmation &<br/>Suspend BitLocker (-RebootCount 0)"]
    H -- "N / Fail" --> Z2["Abort Cleanly (Exit 2)"]
    H -- "Y / Off" --> I["Checks 2-4: UEFI/SetupMode, 2023 .bin Payloads,<br/>No Pending Reboot & No Same-Reboot BIOS Flash"]
    I --> M["Check 5-6: Select Mode [1: 0x5944 | 2: 0x0040]<br/>(Zero DBX Revocations) & Confirm AC Power"]
    M --> J["Check 7/7: Bitwise Merge AvailableUpdates,<br/>Trigger Secure-Boot-Update & Reboot (1-2x)"]
```

---

## Official Microsoft Documentation References

* [Windows Secure Boot Key Creation and Management Guidance (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance)
* [Manage Secure Boot Updates — 2023 CAs & Sequencing (Microsoft Learn)](https://learn.microsoft.com/en-us/azure/azure-local/manage/manage-secure-boot-updates)
* [What's New in Windows 11, version 25H2 (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-25h2)
* [What's New in Windows 11, version 26H2 (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-26h2)
* [Features Removed or No Longer Developed in Windows (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/whats-new/removed-features)
* [SecureBoot PowerShell Module (`Confirm-SecureBootUEFI` / `Get-SecureBootUEFI`)](https://learn.microsoft.com/en-us/powershell/module/secureboot/)
* [BitLocker PowerShell Module (`Get-BitLockerVolume` / `Suspend-BitLocker`)](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume)
* [`manage-bde protectors` Command-Line Reference](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-protectors)
* [Trusted Platform Module PowerShell Module (`Get-Tpm`)](https://learn.microsoft.com/en-us/powershell/module/trustedplatformmodule/get-tpm)
* [`Win32_Tpm` Class (`SpecVersion`)](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-tpm)
* [`SetThreadExecutionState` Win32 API](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate)
* [`SetConsoleMode` Win32 API (`ENABLE_QUICK_EDIT_MODE` / `ENABLE_EXTENDED_FLAGS`)](https://learn.microsoft.com/en-us/windows/console/setconsolemode)
