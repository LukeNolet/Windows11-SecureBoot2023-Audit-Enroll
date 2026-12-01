# Windows 10 & Windows 11 UEFI Secure Boot 2023 Verification & Enrollment

![OS](https://img.shields.io/badge/OS-Windows%2010%20%7C%2011%20%7C%20All%20Builds%201507--26H2-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20StrictMode%202.0-5391FE?logo=powershell)
![Encoding](https://img.shields.io/badge/Encoding-ASCII%20CRLF-2EA44F)
![Release](https://img.shields.io/badge/Release-v3.1.0-blue)

A standalone, pure ASCII CRLF Windows Command Script (`.cmd`) and Windows PowerShell 5.1 (`Set-StrictMode -Version 2.0`) polyglot toolkit organized into **two dedicated standalone tracks** for auditing Unified Extensible Firmware Interface (UEFI) Secure Boot 2023 certificate readiness and safely staging additive **2023 Secure Boot CA, KEK, and Boot Manager** updates without triggering BitLocker `PCR[7]` recovery prompts or applying irreversible DBX revocations:

* **Main Standalone (`scripts/`):** Purpose-built for **Windows 11 `25H2` and newer** (`Build 26200+`, `25H2`, `26H2+`) using streamlined modern APIs and live `WinCsFlags.exe` inspection.
* **Compatibility Standalone (`scripts/compat/`):** Purpose-built for **Windows 11 `24H2` and older & all Windows 10 builds** (`1507`–`22H2` / LTSC / ESU & `21H2`–`24H2`, `Builds 10240–26199`) with full multi-layer official-API compatibility fallbacks.

---

## Standalone Track Selection

| Track | Script Paths | Target OS & Builds | Key Design Focus |
| :--- | :--- | :--- | :--- |
| **Main Standalone (Recommended for 25H2+)** | `scripts/Check-SecureBoot2023.cmd`<br/>`scripts/Update-SecureBoot.cmd` | **Windows 11 `25H2`, `26H2` & newer**<br/>(`Build 26200+`, `x64` / `ARM64`) | Streamlined modern APIs (`Confirm-SecureBootUEFI`, `Get-ScheduledTask`, `Get-Tpm`, `Get-MpComputerStatus`, `Win32_EncryptableVolume` CIM methods, `Win32_Battery`, live `WinCsFlags.exe /query --key F33E0C8E002`, zero legacy Win10 workarounds). Exits `11` if run on `< 26200` and points to `scripts/compat/`. |
| **Compatibility Standalone (24H2 & Older)** | `scripts/compat/Check-SecureBoot2023-Compat.cmd`<br/>`scripts/compat/Update-SecureBoot-Compat.cmd` | **Windows 10 (`1507`–`22H2` / LTSC / ESU)** & **Windows 11 (`21H2`–`24H2`)**<br/>(`Builds 10240–26199`, `x86` / `x64` / `ARM64`) | Layered official-API fallbacks (`ReleaseId`/`1507`, `UEFISecureBootEnabled`/`PEFirmwareType`, `Win32_Tpm` TPM 1.2 vs 2.0, `schtasks.exe`, `manage-bde.exe`, `HARDWARE\DESCRIPTION\System\BIOS`, Defender registry fallback, legacy `conhost.exe`) with zero removed 24H2 APIs. Exits `11` if run on `>= 26200` and points to `scripts/`. |

---

## Why This Matters (2026 Certificate Expiration Milestones)

Microsoft's original 2011 Secure Boot certificates expire in two waves:

| Expiring 2011 Certificate | UEFI Store | Expiration | 2023 Replacement Certificate(s) |
| :--- | :--- | :--- | :--- |
| `Microsoft Corporation KEK CA 2011` | `KEK` | June 2026 | `Microsoft Corporation KEK 2K CA 2023` |
| `Microsoft Corporation UEFI CA 2011` | `db` | June 2026 | `Microsoft UEFI CA 2023` & `Microsoft Option ROM UEFI CA 2023` |
| `Microsoft Windows Production PCA 2011` | `db` | October 2026 | `Windows UEFI CA 2023` |

---

## Supported Windows 10 & Windows 11 Versions (All Builds)

| OS Family | Supported Versions | OS Build Range | Editions & Architectures | Standalone Track | Enrollment Support |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Windows 10** | `1507`, `1511`, `1607` (LTSB 2016), `1703`, `1709`, `1803`, `1809` (LTSC 2019), `1903`, `1909`, `2004`, `20H2`, `21H1`, `21H2` (LTSC 2021), `22H2` (+ ESU) | `10240` – `19045+` | Home, Pro, Enterprise, Education, IoT / LTSC (`x86`, `x64`, `ARM64`) | **Compatibility Standalone** (`scripts/compat/`) | Supported on builds with `\Microsoft\Windows\PI\Secure-Boot-Update` & `SecureBootUpdates\*.bin` (e.g., patched `22H2` / ESU / LTSC `2019`/`2021`); Mode 2 (`0x0040`) provided as minimal fallback |
| **Windows 11 (21H2–24H2)** | `21H2`, `22H2`, `23H2`, `24H2` | `22000` – `26199` | Home, Pro, Enterprise, Education, IoT / LTSC (`x64`, `ARM64`) | **Compatibility Standalone** (`scripts/compat/`) | **Full support** — Mode 1 (`0x5944`) & Mode 2 (`0x0040`), zero `wmic.exe` / deprecated APIs |
| **Windows 11 (25H2+)** | **`25H2`**, **`26H2`** & newer | `26200+` | Home, Pro, Enterprise, Education, IoT / LTSC (`x64`, `ARM64`) | **Main Standalone** (`scripts/`) | **Full support** — Mode 1 (`0x5944`) & Mode 2 (`0x0040`), live `WinCsFlags.exe` audit, zero legacy bloat or deprecated APIs |

* **Windows 11 24H2 / 25H2 / 26H2 Compliance:** Neither track uses any removed or deprecated Windows component (`wmic.exe`, Windows PowerShell 2.0, `VBScript`/`MSHTA.exe`, and `Get-WmiObject` are completely absent across all four scripts).
* **Zero External Files, Zero Temp Files, Zero Disk Logs:** Every `.cmd` file is 100% self-contained and executes its embedded Windows PowerShell 5.1 payload directly in memory without creating temporary files or log artifacts on disk.
* **Runtime & Firmware:** Built-in Windows PowerShell 5.1 and `cmd.exe` (no external modules or internet access required). Requires UEFI Native mode (non-Legacy/CSM), Secure Boot Enabled, and `SetupMode = 0` (User/Deployed Mode).

---

## Key Capabilities (Both Standalone Tracks)

* **Hardened Administrator Detection & Signed UAC Elevation (`Sysnative`-Aware):** Uses `%SYS_DIR%\fltmc.exe` with `%SYS_DIR%\whoami.exe /groups` (`S-1-16-12288` High Mandatory Level SID) fallback — works reliably even when the Windows Server (`LanmanServer`) service is stopped. Prompts `[Y/N]` (60-second timeout defaulting to `No`) and elevates Microsoft-signed `System32\cmd.exe /d /c call` via `[System.IO.Path]::GetDirectoryName` (literal-path safe for spaces, parentheses, `&`, `!`, and `[ ]`).
* **Automatic Windows Terminal Launch:** Once elevated, automatically opens a dedicated elevated Windows Terminal window (`wt.exe -w new new-tab --title ... -- cmd.exe /d /c call ...`) when Windows Terminal is installed and `$env:WT_SESSION` is not already active, escaping `;` in paths and guarding against relaunch loops via `SB_WT_LAUNCHED=1`. Falls back seamlessly to `conhost.exe` if `wt.exe` is unavailable.
* **Session-Only Console Safety & Key-Flushed Exit Wait (Restored in `try/finally`):** Zero registry or power-plan modifications. Uses Win32 `SetThreadExecutionState` (anti-sleep), Win32 `SetConsoleMode` (`ENABLE_EXTENDED_FLAGS` without `ENABLE_QUICK_EDIT_MODE` to prevent accidental click-pause), PowerShell 5.1-safe `OSC 9;4` progress indicators inside Windows Terminal, and a **250 ms key-buffer flush + explicit `ENTER` / `ESC` exit wait** (automatically skipped if stdin is redirected) so stray keystrokes never dismiss the verdict prematurely.
* **Read-Only Pre-Flight Gates Before Touching BitLocker (Checks 1–5):** Both enrollment scripts verify UEFI Secure Boot / `SetupMode`, existing 2023 compliance (`[SKIP]`), scheduled task & non-DBX `.bin` payloads, pending OS/BIOS restarts (`ConfigManagerErrorCode = 14`), Deployment Mode selection, and `Win32_Battery` AC power verification *before* prompting to suspend BitLocker — preventing unnecessary BitLocker suspension on blocked, battery-aborted, or already-compliant systems.
* **Locale-Independent BitLocker & Windows Home Device Encryption (`-rc 2` or `-rc 0`):** Uses `Get-BitLockerVolume` and `Win32_EncryptableVolume` CIM methods (`GetProtectionStatus`, `GetConversionStatus`, `GetKeyProtectors` — all validating `ReturnValue -eq 0`) plus `manage-bde.exe` fallback in the Compat track. Verifies Recovery Password protector presence and lets operators choose:
  * **`[1]` 2 Reboot Cycles (`-RebootCount 2` / `DisableCount = 2` / `-rc 2` — Recommended):** Auto-resumes BitLocker protection after 2 restarts per Microsoft guidance.
  * **`[2]` Indefinite (`-RebootCount 0` / `DisableCount = 0` / `-rc 0`):** Remains suspended until manually re-enabled via `manage-bde -protectors -enable %SystemDrive%`.
* **Automatic `Win32_Battery` Power Detection + Operator Confirmation:** Inspects `Win32_Battery.BatteryStatus` to detect discharging battery state (`1`, `4`, `5`) vs. AC/charging (`2`, `6`, `7`, `8`, `9`) or desktop/no-battery systems, issuing a prominent battery warning if unplugged before requiring operator confirmation of AC/UPS power.
* **Authoritative 2023 Readiness, Error Decoding & Event Filtering:** Audits all 5 `db` certificates and both `KEK` certificates, authoritative `WindowsUEFICA2023Capable` (`0`/`1`/`2`), `UEFICA2023Status` (`NotStarted` / `InProgress` / `PendingReboot` / `Updated` / `Failed`), decoded `AvailableUpdates` & GPO/Intune `AvailableUpdatesPolicy`, `HighConfidenceOptOut`, `MicrosoftUpdateManagedOptIn`, `BucketConfidenceLevel`/`BucketId`, `DeviceAttributes`, live `WinCsFlags.exe /query --key F33E0C8E002` (`25H2+`), inline `UEFICA2023Error` code explanations (in both audit and enrollment scripts), and separate `Microsoft-Windows-TPM-WMI` status (`1801`/`1808`) and blocker (`1032`/`1795`/`1796`/`1802`/`1803`) events (suppressing historical blocker alerts already superseded by a newer `Event ID 1808`).
* **Safe Additive Enrollment Only:** Offers **Mode 1 (`0x5944`)** or **Mode 2 (`0x0040`)**, merges bits via unsigned `[uint32]` `-bor`, and **never sets irreversible DBX revocation flags**.

---

## Compatibility Fallback Layers (`scripts/compat/` Track)

The Compatibility Standalone track (`24H2` and older / Windows 10) retains tiered official-API fallback chains so older Windows 10 builds, Windows Home editions, non-English locales, and minimal images degrade gracefully without crashing:

| Capability | Layer 1 (Primary) | Layer 2 (Fallback) | Layer 3 / Safe Degradation |
| :--- | :--- | :--- | :--- |
| **Administrator Check** | `%SYS_DIR%\fltmc.exe` | `%SYS_DIR%\whoami.exe /groups` (`S-1-16-12288`) | Prompted signed `cmd.exe /d /c call` UAC elevation (`60s`, default `No`) |
| **OS Version & Build** | `CurrentVersion\DisplayVersion` (Win10 `20H2+` / Win11) | `CurrentVersion\ReleaseId` (Win10 `1507`–`2004`) | `[Environment]::OSVersion.Version.Build` + `1507` / build-to-family normalization |
| **Secure Boot State** | `Confirm-SecureBootUEFI` (`SecureBoot` module) | `HKLM\...\SecureBoot\State\UEFISecureBootEnabled` | `HKLM\...\Control\PEFirmwareType` (`2` = UEFI) -> Legacy BIOS blocker (`Exit 1`/`3`) |
| **TPM 1.2 vs. TPM 2.0** | `Get-Tpm` + `Win32_Tpm.SpecVersion` (CIM) | `Win32_Tpm` (`IsEnabled/IsActivated_InitialValue`) | Advisory only on Windows 10 (never mislabels TPM 1.2 as 2.0 or blocks Win10 Secure Boot updates) |
| **BitLocker / Device Encryption** | `Get-BitLockerVolume` / `Suspend-BitLocker -RebootCount 2\|0` | `Win32_EncryptableVolume` CIM (`GetProtectionStatus`, `GetConversionStatus`, `GetKeyProtectors`, `DisableKeyProtectors(DisableCount=2\|0)`, all checking `ReturnValue = 0`) | `%SYS_DIR%\manage-bde.exe` (`-status` / `-protectors -disable -rc 2\|0`) -> Safe `Unknown` operator gate |
| **Scheduled Task (`Secure-Boot-Update`)** | `Get-ScheduledTask` / `Start-ScheduledTask` | `%SYS_DIR%\schtasks.exe` (`/query /fo LIST` / `/run`) | Clear remediation message instructing cumulative/ESU update installation (`Exit 9`) |
| **OEM BIOS / UEFI Firmware Info** | `SecureBoot\Servicing\DeviceAttributes` | `Win32_BIOS` CIM (`SMBIOSBIOSVersion` / `ReleaseDate`) | `HKLM\HARDWARE\DESCRIPTION\System\BIOS` (`BIOSVersion` / `BIOSReleaseDate`) |
| **Defender Tamper Protection** | `Get-MpComputerStatus` (`.IsTamperProtected`) | `HKLM\SOFTWARE\Microsoft\Windows Defender\Features\TamperProtection` | Graceful `Off / Not Enforced` report on older builds |
| **Boot Manager Readiness** | Authoritative `WindowsUEFICA2023Capable >= 2` | `UEFICA2023Status = Updated` (older Win10 builds lacking `WindowsUEFICA2023Capable`) | Never falsely reports `FULLY READY` when `0x0100` Boot Manager update has not applied |
| **Console Host & Progress** | Auto Windows Terminal (`wt.exe -w new`, `SB_WT_LAUNCHED=1` guard, `OSC 9;4`) | Legacy `conhost.exe` (suppresses `OSC 9;4` when `WT_SESSION` is absent) | Win32 `SetThreadExecutionState` / `SetConsoleMode` and key-flushed exit wait degrade safely if redirected/headless |
| **64-bit Path Resolution** | `%WINDIR%\Sysnative` in CMD when launched under 32-bit WOW64 | `[Environment]::SystemDirectory` inside 64-bit PowerShell (`System32` on native x64, ARM64, and 32-bit x86) | Literal `[IO.Path]::GetDirectoryName` + `[char]34` quoting + `;` escaping for paths with spaces, `&`, `!`, `(`, `)`, `[`, `]`, and `;` |

---

## Quick Start

1. Copy the `scripts/` folder (or just the single `.cmd` file you need) to a local folder or removable USB drive.
2. Run the audit script matching the target OS:
   * **Windows 11 `25H2` & newer (`Build 26200+`):** `scripts\Check-SecureBoot2023.cmd`
   * **Windows 11 `24H2` & older / Windows 10 (`Builds 10240–26199`):** `scripts\compat\Check-SecureBoot2023-Compat.cmd`
3. If the audit reports **ACTION NEEDED** or **PARTIAL 2023 ENROLLMENT**, verify that:
   * Your 48-digit BitLocker Recovery Key is backed up (Entra ID, Active Directory, Microsoft Account, or offline copy).
   * No OEM BIOS/UEFI firmware update is pending for the next reboot (always apply OEM BIOS updates on a separate reboot first).
   * The device is connected to reliable AC power / UPS.
4. Run the matching enrollment script (`scripts\Update-SecureBoot.cmd` for `25H2+`, or `scripts\compat\Update-SecureBoot-Compat.cmd` for `24H2` & older):
   * Read-only pre-flight gates verify UEFI Secure Boot, `SetupMode = 0`, task & `.bin` payloads, and pending reboots/BIOS state first.
   * Select **Mode 1 (`0x5944` - Recommended)** or **Mode 2 (`0x0040` - DB Only)**.
   * Verify AC power telemetry (`Win32_Battery`) and confirm AC/UPS connection (`Y`).
   * If BitLocker is active, confirm recovery key backup and choose **`[1]` 2 reboot cycles (`-rc 2`, auto-resumes)** or **`[2]` indefinite (`-rc 0`)**.
5. Perform a **full Restart** (not Fast Startup Shutdown). Up to **two full restarts** may be required on some OEM firmware to commit KEK, DB, and the 2023-signed Windows Boot Manager.
6. Re-run the matching audit script to confirm `FULLY READY`, then verify BitLocker protection is active (or re-enable manually if you chose indefinite `-rc 0`):
   ```cmd
   manage-bde -status %SystemDrive%
   manage-bde -protectors -enable %SystemDrive%
   ```

---

## `AvailableUpdates` Bitmask Reference

Located at `HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot\AvailableUpdates` (`REG_DWORD`):

| Bit / Value | Category | Purpose | Set by Enrollment Scripts? |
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

## Prompt Timeouts & Exit Codes

| Prompt / Condition | Timeout | Default | Exit Code / Behavior |
| :--- | :--- | :--- | :--- |
| **UAC Elevation Prompt (All Scripts)** | `60s` | `No` | Verified via `fltmc.exe` + `whoami /groups` (`S-1-16-12288`); aborts cleanly with exit code `1` if declined or timed out. |
| **Windows Terminal Auto-Launch (All Scripts)** | Automatic | Auto | Automatically switches to elevated Windows Terminal (`-w new`) when installed and not already in `WT_SESSION` (guarded by `SB_WT_LAUNCHED=1`); falls back to `conhost.exe` if unavailable. |
| **OS Track Boundary Guard (All Scripts)** | Automatic | — | Exits `11` and directs operator to `scripts/` (`>= 26200`) or `scripts/compat/` (`10240–26199`). |
| **Same-Reboot BIOS Update Guard (Update Scripts)** | Interactive | None | Blocks if OS or firmware restart (`ConfigManagerErrorCode=14`) is pending or if an OEM BIOS flash is queued; exits `5`. |
| **Deployment Mode (Update Scripts)** | Interactive | None | `1` = `0x5944` (Full additive 2023 rollout); `2` = `0x0040` (DB only); `Q` exits `6` before touching BitLocker. |
| **BitLocker Recovery Key & Suspension (Update Scripts)** | Interactive | None | Verifies backup confirmation, offers **`[1]` 2 reboot cycles (`-rc 2` / `DisableCount=2`)** or **`[2]` indefinite (`-rc 0` / `DisableCount=0`)**, and verifies suspension succeeded; exits `2` on decline/failure. |
| **Power Source Detection & AC Verification (Update Scripts)** | Interactive | None | Reads `Win32_Battery.BatteryStatus`, warns loudly if discharging on battery, and requires `Y` confirmation to proceed; `N` exits `6`. |
| **Exit Confirmation (All Scripts)** | Interactive | — | Flushes buffered keystrokes for `250 ms`, then waits for `ENTER` or `ESC` (auto-skipped if stdin is redirected). |

### Exit Code Reference

| Exit Code | Audit Scripts (`Check-*`) | Enrollment Scripts (`Update-*`) |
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
| **`11`** | Wrong OS track (`25H2+` vs `<= 24H2` / pre-Win10) | Wrong OS track (`25H2+` vs `<= 24H2` / pre-Win10) |
| **`12`** | — | `\Microsoft\Windows\PI\Secure-Boot-Update` task is disabled |
| **`20`** | Update Staged / Reboot Required (`InProgress`, `PendingReboot`, or queued flags) | — |
| **`99`** | No longer used: a missing payload marker now exits `1` (shared launcher) | No longer used: a missing payload marker now exits `1` (shared launcher) |

---

## Shared launcher, switches and exit codes

The `.cmd` launcher part of all four scripts is the shared **LAUNCHER v1** block from
[Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-/tree/main/launcher),
the same in every toolkit repo. Run any script with `/?` to list its switches.

| Switch | Effect |
| :--- | :--- |
| `/ForcePS5` | Use Windows PowerShell 5.1 even if PowerShell 7 is installed |
| `/NonInteractive` | No prompts or pauses; exits with code `1` instead of asking for UAC |
| `/NoWT` | Stay in the current console instead of reopening in Windows Terminal |
| `/NoLog` | Do not write a log file |
| `/AllowScroll` | Keep normal scrollback during the run (the no-scroll screen is the default) |
| `/?` | Show usage and exit |

Switches accept `/` or `-` and are forwarded through UAC and the Windows Terminal handoff.
Unknown switches print a warning instead of being ignored silently. UAC defaults to
**No** after 60 seconds.

Standard exit codes: `0` OK or warnings only, `1` script error / not admin / UAC
declined / payload marker missing / PowerShell not found, `2` blocked or critical
finding, `3` and up tool-specific. Secure Boot keeps its documented codes in the table above (the audit scripts still return `1` for Legacy BIOS / CSM).

If the run ends while the no-scroll screen is active (for example PowerShell is
killed), the launcher restores the normal screen and prints the captured output so it
can still be scrolled and copied.

Every pull request runs `.github/workflows/verify-toolkit.yml`: `tools/verify-toolkit.mjs`
(ASCII and CRLF, launcher block identical to `tools/launcher-block.cmd`, versions in
agreement, known-bad patterns) and `tools/Test-ToolkitLaunchers.ps1` on Windows
(`/?` smoke test, every payload and `.ps1` parsed with PowerShell 5.1 and 7). To pick
up a new launcher version, copy `launcher/launcher-block.cmd` from the sub-components
repo to `tools/` and run `node tools/sync-launcher.mjs`.

## Execution Flow

```mermaid
flowchart TD
    A["Select Track by OS Build"] --> B1{"Windows 11 25H2+?<br/>(Build >= 26200)"}
    B1 -- "Yes" --> M1["Main Standalone<br/>scripts/Check-SecureBoot2023.cmd"]
    B1 -- "No (10240-26199)" --> C1["Compatibility Standalone<br/>scripts/compat/Check-SecureBoot2023-Compat.cmd"]
    M1 --> UAC["Admin Check (fltmc + whoami S-1-16-12288)<br/>Prompt UAC (60s, No) -> Auto Windows Terminal<br/>OS Track Guard (Exit 11 if mismatched)"]
    C1 --> UAC
    UAC --> E["Single-Process PS 5.1 Audit (Checks 1-8)<br/>UEFI, SetupMode, TPM, 2011/2023 DB & KEK,<br/>Capable, WinCsFlags (25H2+), TPM-WMI, Error Decoder, BitLocker"]
    E -- "Exit 0" --> F["Fully Ready (2023 DB + KEK + BootMgr)<br/>250ms Key-Flushed ENTER Exit"]
    E -- "Exit 10 / 20" --> G["Display BitLocker PCR[7] & Recovery Key Warning<br/>(Run Matching Update Script Separately)"]
    G --> I["Checks 1-5 (All Read-Only First): UEFI/SetupMode, Skip if Compliant,<br/>2023 .bin Payloads, No Pending Reboot/BIOS Flash,<br/>Select Mode [1: 0x5944 | 2: 0x0040], Win32_Battery & AC Power Check"]
    I -- "Blocked / Skip / Q / Battery Abort" --> Z1["Exit Cleanly Without Touching BitLocker"]
    I -- "Confirmed" --> H["Check 6/7: Recovery Key Backup Gate & Suspend BitLocker<br/>[1] 2 Reboots (-rc 2 / DisableCount=2) | [2] Indefinite (-rc 0)"]
    H -- "N / Q / Fail" --> Z2["Abort Cleanly (Exit 2)"]
    H -- "Suspended / Off" --> J["Check 7/7: Bitwise Merge AvailableUpdates (Zero DBX Revocations),<br/>Trigger Secure-Boot-Update, 10s Status + Error Decoder<br/>Perform 1-2 Full Restarts & Re-Verify"]
```

---

## Official Microsoft Documentation References

* [Windows Secure Boot Key Creation and Management Guidance (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance)
* [Registry Key Updates for Secure Boot: Windows Devices with IT-Managed Updates (Microsoft Support)](https://support.microsoft.com/en-us/topic/registry-key-updates-for-secure-boot-windows-devices-with-it-managed-updates-a7be69c9-4634-42e1-9ca1-df06f43f360d)
* [Manage Secure Boot Updates — 2023 CAs & Sequencing (Microsoft Learn)](https://learn.microsoft.com/en-us/azure/azure-local/manage/manage-secure-boot-updates)
* [What's New in Windows 11, version 25H2 (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-25h2)
* [What's New in Windows 11, version 26H2 (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-26h2)
* [Features Removed or No Longer Developed in Windows (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/whats-new/removed-features)
* [SecureBoot PowerShell Module (`Confirm-SecureBootUEFI` / `Get-SecureBootUEFI`)](https://learn.microsoft.com/en-us/powershell/module/secureboot/)
* [BitLocker PowerShell Module (`Get-BitLockerVolume` / `Suspend-BitLocker`)](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume)
* [`Win32_EncryptableVolume` Class (`GetProtectionStatus` / `GetConversionStatus` / `GetKeyProtectors` / `DisableKeyProtectors`)](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume)
* [`DisableKeyProtectors` Method (`DisableCount` Parameter)](https://learn.microsoft.com/en-us/windows/win32/secprov/disablekeyprotectors-win32-encryptablevolume)
* [`manage-bde protectors` Command-Line Reference (`-disable -rc`)](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-protectors)
* [`Win32_Battery` Class (`BatteryStatus` Values)](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-battery)
* [Trusted Platform Module PowerShell Module (`Get-Tpm`)](https://learn.microsoft.com/en-us/powershell/module/trustedplatformmodule/get-tpm)
* [`Win32_Tpm` Class (`SpecVersion`)](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-tpm)
* [Well-Known Security Identifiers (`S-1-16-12288` High Mandatory Level)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/understand-security-identifiers)
* [`SetThreadExecutionState` Win32 API](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate)
* [`SetConsoleMode` Win32 API (`ENABLE_QUICK_EDIT_MODE` / `ENABLE_EXTENDED_FLAGS`)](https://learn.microsoft.com/en-us/windows/console/setconsolemode)
