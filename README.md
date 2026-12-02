# Secure Boot 2023 Certificate Audit and Enrollment for Windows 10 and Windows 11

![OS](https://img.shields.io/badge/OS-Windows%2010%20%7C%20Windows%2011-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/Windows%20PowerShell-5.1-5391FE?logo=powershell)
![Release](https://img.shields.io/badge/Release-v4.3.1-blue)
![License](https://img.shields.io/badge/License-MIT-green)

Check whether a Windows PC is ready for the Microsoft Secure Boot 2023 certificates
(Windows UEFI CA 2023, Microsoft UEFI CA 2023 and KEK 2K CA 2023), and install them
safely when it is not. Written in PowerShell for Windows 10 and Windows 11. The Microsoft 2011 Secure Boot certificates
reached their expiry dates in June and October 2026. These scripts read the UEFI `db`
and `KEK` certificates, the Windows servicing registry values and events, TPM and
BitLocker, and then tell you plainly what to do next.

Each script is one self-contained `.cmd` file. Download it, double-click it, and it
asks for administrator rights. There is nothing to install.

---

## Which script do I run?

All main scripts are in the repository root. Pick the pair that matches your Windows
version (press `Win + R`, type `winver`).

| Your Windows | Check (read-only) | Install the 2023 certificates |
| :--- | :--- | :--- |
| Windows 11 25H2 and newer (build 26200+) | `Check-SecureBoot2023.cmd` | `Update-SecureBoot.cmd` |
| Windows 11 21H2 to 24H2, all Windows 10 (builds 10240 to 26199) | `Check-SecureBoot2023-Compat.cmd` | `Update-SecureBoot-Compat.cmd` |
| PC boots in Legacy BIOS (CSM) mode | `legacy-bios\Check-LegacyBios-UefiReadiness.cmd` | (switch to UEFI first) |

If you start the wrong one, it stops with exit code `11` and names the right script.
If the check finds the PC booting in Legacy BIOS mode, it stops with exit code `3` and
points you to the Legacy BIOS readiness check.

---

## Why this matters

| 2011 certificate | Store | Expiry | 2023 replacement |
| :--- | :--- | :--- | :--- |
| Microsoft Corporation KEK CA 2011 | KEK | June 2026 | Microsoft Corporation KEK 2K CA 2023 |
| Microsoft Corporation UEFI CA 2011 | db | June 2026 | Microsoft UEFI CA 2023 and Microsoft Option ROM UEFI CA 2023 |
| Microsoft Windows Production PCA 2011 | db | October 2026 | Windows UEFI CA 2023 |

A PC that keeps only the 2011 certificates still boots, but it cannot receive new
Secure Boot protections, including boot manager security fixes signed with the 2023
certificate.

---

## Quick start

1. Run the **check** script for your Windows version. It changes nothing.
2. If it says **FULLY READY** (exit `0`), you are done.
3. If it says **ACTION NEEDED** (exit `10`) or **PARTIAL**, before installing:
   * Back up the BitLocker recovery key (Microsoft account, Entra ID, Active Directory or a printed copy).
   * Make sure no firmware (BIOS/UEFI) update is waiting for the next restart.
   * Plug the PC into mains power. On battery, or when the power source cannot be
     read, the update script asks you to type **`CONTINUE`** before it goes on.
4. Run the matching **update** script. It runs read-only checks first, shows exactly
   what it will change, and only continues when you type **`APPLY`**. If BitLocker is
   on, it then asks you to type **`SUSPEND`** before it suspends BitLocker.
5. Restart (a full restart, not shut down). Some PCs need two restarts.
6. Run the check script again. If you chose to suspend BitLocker until re-enabled,
   turn it back on with `manage-bde -protectors -enable %SystemDrive%`.

Exit `20` from the check means an update is already staged and waits for a restart.

---

## What the update script changes

Nothing is changed until you type `APPLY`, and BitLocker is not touched until you also
type `SUSPEND`. After that it:

1. Suspends BitLocker on the system drive if it is on (you choose: for 2 restarts, which
   resumes on its own, or until you re-enable it). If the BitLocker state cannot be read,
   it asks for `CONTINUE` instead and suspends nothing.
2. Adds the chosen bits to `HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot\AvailableUpdates`.
3. Starts the `\Microsoft\Windows\PI\Secure-Boot-Update` scheduled task.

Windows writes the firmware (UEFI) variables itself during the next restarts. The
scripts never set the DBX revocation bits, which cannot be undone.

| Mode | Value | What it asks Windows to do |
| :--- | :--- | :--- |
| 1 (recommended) | `0x5944` | KEK 2023, Windows UEFI CA 2023, the 2023-signed boot manager, and the third-party and Option ROM 2023 CAs where the 2011 third-party CA is present |
| 2 (db only) | `0x0040` | Windows UEFI CA 2023 in `db` only |

### `AvailableUpdates` bits

<details>
<summary>AvailableUpdates bits (click to expand)</summary>

| Bit | Meaning | Set by these scripts |
| :--- | :--- | :--- |
| `0x0004` | Add Microsoft Corporation KEK 2K CA 2023 to KEK | Mode 1 |
| `0x0040` | Add Windows UEFI CA 2023 to db | Mode 1 and 2 |
| `0x0100` | Install the boot manager signed by Windows UEFI CA 2023 | Mode 1 |
| `0x0800` | Add Microsoft Option ROM UEFI CA 2023 to db | Mode 1 (with `0x4000`) |
| `0x1000` | Add Microsoft UEFI CA 2023 to db | Mode 1 (with `0x4000`) |
| `0x4000` | Apply `0x0800` and `0x1000` only if the 2011 third-party CA is present | Mode 1 |
| `0x0002`, `0x0080`, `0x0200`, `0x0400` | Revocations (DBX, PCA 2011, SVN, SBAT). Cannot be undone | Never (reported only) |

---

</details>

## Exit codes

<details>
<summary>Exit codes (click to expand)</summary>

Shared codes for every toolkit script: `0` OK, `1` error (also: not admin, UAC
declined), `2` blocked, `3` and up tool-specific.

| Code | Check scripts | Update scripts | Legacy BIOS check |
| :--- | :--- | :--- | :--- |
| `0` | Fully ready | Staged, or already up to date, or `/NonInteractive` pre-flight finished | Ready to convert, or already UEFI |
| `1` | Error (for example the `db` variable could not be read) | Error | Error |
| `2` | | BitLocker backup declined, unknown BitLocker state not confirmed, or suspension failed | Blocker found (mbr2gpt validation failed) |
| `3` | Legacy BIOS (CSM) boot mode | Legacy BIOS (CSM) boot mode | |
| `4` | Secure Boot off, or firmware in Setup Mode | Secure Boot off | |
| `5` | | Restart or firmware update pending | |
| `6` | | Cancelled (mode, power, BitLocker suspension mode, `APPLY` or `SUSPEND` prompt) | |
| `7` | | Registry write blocked (permissions or security software) | |
| `8` | | Firmware in Setup Mode (restore factory keys) | |
| `9` | | Scheduled task or 2023 update files missing (install Windows updates) | |
| `10` | Action needed | | |
| `11` | Wrong script for this Windows version | Wrong script for this Windows version | |
| `12` | | Secure-Boot-Update task disabled | |
| `20` | Update staged, restart needed | | |

In a `/NonInteractive` run without Administrator rights (no UAC question is possible), and when
the UAC question is declined or times out, the launcher writes `logs\Launcher_Debug.log` next
to the script (else `%TEMP%`; one file, overwritten; no computer, user or path names) and
prints one line: `[ABORTED] Not running as Administrator. Log: <path>`; exit code `1`.

When the script was started without Administrator rights and you accept the UAC prompt,
the first window waits for the elevated window and ends with the same exit code (Ctrl+C in
the elevated window gives `1`). If the elevated window hands the run to Windows Terminal,
that code cannot be read and the first window ends with `0`; add `/NoWT` when a script or
scheduled task needs the real code. Each run also deletes the toolkit's own temporary files
in `%TEMP%` (`tk_paused_*`, `tk_replay_*`, `tk_proc_*`) that are more than a day old, which
Ctrl+C followed by "Terminate batch job (Y/N)? Y" can leave behind.

---

</details>

## What the check script reports

<details>
<summary>What the check script reports (click to expand)</summary>

The check is read-only. It prints eight numbered lines, then a verdict, the required
action steps, advisories and, when an update is needed, a BitLocker warning.

| Line | What it reads | Effect on the verdict |
| :--- | :--- | :--- |
| `[1/8]` Secure Boot state | `PEFirmwareType` (1 = Legacy BIOS), `Confirm-SecureBootUEFI`, then `UEFISecureBootEnabled` | Legacy BIOS: exit `3`. Off: blocker, exit `4` |
| `[2/8]` UEFI firmware mode | `SetupMode` variable | Setup Mode: blocker, exit `4` |
| `[3/8]` TPM | `Win32_Tpm` spec version, `Get-Tpm` | Advisory only (TPM 1.2, not ready, or none) |
| `[4/8]` `db` certificates | Windows Production PCA 2011, Windows UEFI CA 2023, Microsoft Corporation UEFI CA 2011, Microsoft UEFI CA 2023, Microsoft Option ROM UEFI CA 2023 | `db` unreadable: exit `1` |
| `[5/8]` `KEK` certificates | Microsoft Corporation KEK CA 2011, Microsoft Corporation KEK 2K CA 2023 | |
| `[6/8]` Servicing | Firmware version and date; `UEFICA2023Status`, `WindowsUEFICA2023Capable`, `UEFICA2023Error` and `UEFICA2023ErrorEvent`; `AvailableUpdates` and `AvailableUpdatesPolicy` (bits decoded, revocation bits flagged in red); `HighConfidenceOptOut`, `MicrosoftUpdateManagedOptIn`, `ConfidenceLevel` / `BucketHash`; `WinCsFlags.exe /query` (query only); the `Secure-Boot-Update` task and the `.bin` payloads in `%WINDIR%\System32\SecureBootUpdates`; TPM-WMI events in the System log | Decides ready, staged or action needed |
| `[7/8]` Endpoint security | Third-party antivirus (Security Center), Defender Tamper Protection | Warning box when an update is needed |
| `[8/8]` BitLocker | Shared `Toolkit-BitLockerStatus` on the system drive, recovery password protector | Critical warning box when on or unknown and an update is needed |

**Verdicts:** `FULLY READY` (exit `0`: 2023 `db`, KEK 2023, booting the 2023-signed boot
manager, third-party 2023 CAs where the 2011 one is present, nothing staged),
`UPDATE STAGED` (exit `20`), `PARTIAL 2023 ENROLLMENT` and `ACTION NEEDED` (exit `10`),
`NOT READY` (exit `4`).

**TPM-WMI events read** (System log, source `Microsoft-Windows-TPM-WMI`, Microsoft
"Secure Boot DB and DBX variable update events"): `1808` updated (success), `1801`
certificates not yet applied to firmware, `1800` restart required (counted only when it
was logged after the last start), and the blockers `1032` (BitLocker configuration),
`1795`, `1796` (firmware or update error), `1797` (Windows UEFI CA 2023 not in `db`),
`1798` (boot manager not signed with the 2023 CA), `1802` (known firmware issue) and
`1803` (no PK-signed KEK). A blocker older than a `1808` event is shown as superseded.
`UEFICA2023Error` codes the script explains: `0x80070002`, `0x80070005`, `0x80070013`,
`0x80070057`, `0x80070490`, `0x800705B4`, `0xC0000022`, `0xC00000BB`, `0xC000000D`,
`0x800F081F`.

</details>

## What the update script asks, in order

<details>
<summary>What the update script asks, in order (click to expand)</summary>

| Check | Question or gate | Exit when it stops |
| :--- | :--- | :--- |
| 1/7 | UEFI, Secure Boot on, not in Setup Mode; already fully up to date stops here | `3`, `4`, `8`, or `0` |
| 2/7 | `Secure-Boot-Update` task present and enabled, 2023 `.bin` payloads present | `9`, `12` |
| 3/7 | No pending restart (shared `Toolkit-PendingReboot`, including firmware devices); then **Y/N**: no BIOS/UEFI update is queued | `5` |
| 4/7 | Mode `[1]` `0x5944`, `[2]` `0x0040` (skipped if already in `db`), `[Q]` | `6` (or `0`) |
| 5/7 | Power source; battery or unknown needs `CONTINUE` | `6` |
| 6/7 | BitLocker: **Y/N** recovery key backed up (`N` exits `2`), then suspension `[1]` 2 restarts, `[2]` until re-enabled, `[Q]` cancel (`6`). Unknown state needs `CONTINUE` (else `2`) | `2`, `6` |
| - | `APPLY`, then `SUSPEND` when BitLocker is suspended | `6` |
| 7/7 | Suspends BitLocker (`2` on failure), writes `AvailableUpdates` (`7` on failure; BitLocker is then turned back on), starts the task, waits 10 seconds and prints a diagnostic report of the values above | `0` |

`/NonInteractive` runs checks 1 to 3 without the Y/N question and stops before any change.

---

</details>

## Legacy BIOS (CSM) PCs

<details>
<summary>Legacy BIOS (CSM) PCs (click to expand)</summary>

Secure Boot only works when the PC boots in UEFI mode, and UEFI boot needs a GPT system
disk. `legacy-bios\Check-LegacyBios-UefiReadiness.cmd` is read-only. It checks the boot
mode, the Windows version, the system disk layout, runs `mbr2gpt /validate /allowFullOS`
(validation only) on the **system disk** (the one with the active system partition, which
is the disk `mbr2gpt` converts; it says so when Windows is on another disk), checks
BitLocker, and lists the steps:

1. Back up. Suspend BitLocker if it is on.
2. `mbr2gpt /convert /allowFullOS` (cannot be undone; the disk then boots only in UEFI mode).
3. In firmware setup, set the boot mode to UEFI, turn CSM off and turn Secure Boot on.
4. Delete and recreate the BitLocker protectors, then resume BitLocker.
5. Run the Secure Boot check script.

The script never converts the disk itself. It reports `mbr2gpt` return codes with their
Microsoft Learn meaning (0 to 10 and 100); code `6` means an encrypted volume, so it tells
you to suspend BitLocker first. Its `mbr2gpt` logs go to an `mbr2gpt-<date>` folder next
to the log file. Build older than Windows 10 1703 (no `mbr2gpt`): exit `2`.

---

</details>

## Switches, logs and running indicator

<details>
<summary>Switches, logs and running indicator (click to expand)</summary>

| Switch | Effect |
| :--- | :--- |
| `/NonInteractive` | No prompts or pauses. The update script then runs its read-only checks and stops before any change |
| `/NoLog` | Do not write a log file |
| `/NoWT` | Stay in the current console instead of reopening in Windows Terminal |
| `/AllowScroll` | Keep normal scrollback during the run |
| `/ForcePS5` | Use Windows PowerShell 5.1 (these scripts always do) |
| `/AllowPreview` | Use PowerShell 7 preview (pre-release) without asking when no stable PowerShell 7 exists |
| `/?` | Show usage |

* **Log files:** written to a `logs` folder next to the script only, never shown in the
  terminal: a very detailed debug log (environment snapshot, every command with its exit
  code and duration, errors with stack) and a transcript. The last 20 runs are kept. If
  the script folder is not writable the script runs without a log. `/NoLog` turns it off.
* **Running indicator:** the window title shows a spinner, elapsed time and percent
  (for example `[/ RUNNING 00:12 48%] Secure Boot 2023 audit`), and Windows Terminal
  shows progress on the tab and taskbar. It says `WAITING FOR INPUT` when a prompt waits for you.
* **Memory check:** a warning is shown if less than 256 MB of RAM is free (512 MB
  recommended). The script still runs.
* **Unattended approval:** set `TOOLKIT_CONFIRM=APPLY` before starting the update script
  to pre-approve the typed confirmation in an automated run. It approves only that one
  word: the BitLocker suspension (`SUSPEND`) and the power or BitLocker warnings
  (`CONTINUE`) still need someone at the keyboard, so an unattended run cancels there.
  `/NonInteractive` stops after the read-only checks and changes nothing.

---

</details>

## For developers

<details>
<summary>For developers (click to expand)</summary>

* The PowerShell code lives in `components\`. Each root `.cmd` file embeds copies of
  the components it needs between `# >>> COMPONENT <path>` and `# <<< COMPONENT <path>`
  lines. Edit the files in `components\`, then run `node tools/sync-components.mjs`.
* `components\shared\` holds verbatim copies of the shared toolkit components from
  [Powershell-sub-components](https://github.com/LukeNolet/Powershell-sub-components-).
  Do not edit them here. Windows version (`Toolkit-OsInfo`), BitLocker state
  (`Toolkit-BitLockerStatus`), power source (`Toolkit-PowerSource`) and pending restart
  (`Toolkit-PendingReboot`) come from there, so every toolkit gives the same answer.
* The launcher block in every `.cmd` is the shared LAUNCHER v1 block
  (`tools/launcher-block.cmd`, applied with `node tools/sync-launcher.mjs`).
* Every pull request runs `tools/verify-toolkit.mjs` (ASCII, CRLF, launcher block,
  versions), `tools/sync-components.mjs --check`, and `tools/Test-ToolkitLaunchers.ps1`
  on Windows with Windows PowerShell 5.1 (64-bit and 32-bit) and PowerShell 7.
* `.cmd` and `.ps1` files are stored with CRLF line endings, byte for byte (`-text` in `.gitattributes`).
* Pester tests: `tests\SecureBoot.Tests.ps1`, run with
  `powershell -NoProfile -ExecutionPolicy Bypass -File tests\Invoke-PesterTests.ps1` and in
  CI by `.github/workflows/pester-tests.yml` (Windows PowerShell 5.1 64/32-bit and
  PowerShell 7). Firmware, registry, BitLocker and disks are mocked.
* `src\`, `index.html`, `server.ts`: React/Vite web viewer (overview, gate simulator,
  `AvailableUpdates` bitmask and error decoder, script inspector, reference docs).
  `npm run dev` starts it.

</details>

## Dependency check at start

<details>
<summary>Dependency check at start (click to expand)</summary>

Before anything is read or changed, all three scripts check that this PC can run them
(shared `Toolkit-DependencyCheck`) and print one line per problem with an `Action:` line.

| Item | Result when missing | Action shown |
| :--- | :--- | :--- |
| Windows 10 or later (build 10240+) | Stops, exit `1` | Use a supported Windows version |
| Administrator | Stops, exit `1` | Run as administrator |
| PowerShell 5.1 or later, FullLanguage mode | Stops, exit `1` | Update Windows / ask the administrator to allow the tool |
| `Get-CimInstance` (all), `Get-ScheduledTask` and `Start-ScheduledTask` (Update) | Stops, exit `1` | `/ForcePS5` under PowerShell 7, otherwise repair Windows |
| `Confirm-SecureBootUEFI`, `Get-SecureBootUEFI`, `Get-Tpm`, `Get-BitLockerVolume` | Warning; the registry fallbacks are used | none needed |
| 32-bit PowerShell on 64-bit Windows | Warning | Start from the `.cmd`, which opens 64-bit PowerShell |
| PowerShell 7 | Information, or a warning when the installed 7.x is out of support | Whether it can be installed safely and the exact command; optional, the scripts use Windows PowerShell 5.1. PowerShell 7 counts as installed whether it came from the MSI or the Microsoft Store: the launcher and the check look at the MSI path, the Store alias and package, and `pwsh` on `PATH`, and the report says which one was found. Only PowerShell and Windows Terminal published by Microsoft are used (valid Microsoft signature, or the Microsoft Store package from publisher id `8wekyb3d8bbwe`); anything else is ignored with a warning. PowerShell **preview** is used only when no stable PowerShell 7 exists: the tool warns and asks first (default: Windows PowerShell 5.1), `/AllowPreview` skips the question, and a non-interactive run falls back to 5.1. |

The Main and Compat editions stay separate: running the wrong one still ends with exit
code `11` and names the right script.

---

</details>

## Sources

<details>
<summary>Sources (click to expand)</summary>

- [Registry key updates for Secure Boot: Windows devices with IT-managed updates](https://support.microsoft.com/en-us/topic/registry-key-updates-for-secure-boot-windows-devices-with-it-managed-updates-a7be69c9-4634-42e1-9ca1-df06f43f360d) - Microsoft Support: `AvailableUpdates` bits, servicing registry values, task name.
- [Windows Secure Boot key creation and management guidance](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance) - Microsoft Learn: db, KEK and certificate names.
- [MBR2GPT.EXE](https://learn.microsoft.com/en-us/windows/deployment/mbr-to-gpt) - Microsoft Learn: Legacy BIOS check, `/validate /allowFullOS`, disk requirements, return codes, BitLocker protector steps.
- [SecureBoot module](https://learn.microsoft.com/en-us/powershell/module/secureboot/) - Microsoft Learn: `Confirm-SecureBootUEFI`, `Get-SecureBootUEFI`.
- [Suspend-BitLocker](https://learn.microsoft.com/en-us/powershell/module/bitlocker/suspend-bitlocker) - Microsoft Learn: `-RebootCount` 0 to 15, 0 suspends until `Resume-BitLocker`.
- [Secure Boot DB and DBX variable update events](https://support.microsoft.com/en-us/topic/secure-boot-db-and-dbx-variable-update-events-37e47cf8-608b-4a87-8175-bdead630eb69) - Microsoft Support: TPM-WMI event IDs 1032 and 1795 to 1808.
- [Get-BitLockerVolume](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume) - Microsoft Learn: BitLocker status.
- [Win32_EncryptableVolume class](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume) - Microsoft Learn: BitLocker status fallback.
- [DisableKeyProtectors method of the Win32_EncryptableVolume class](https://learn.microsoft.com/en-us/windows/win32/secprov/disablekeyprotectors-win32-encryptablevolume) - Microsoft Learn: suspension for a number of restarts.
- [manage-bde protectors](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-protectors) - Microsoft Learn: `-disable -rc` and `-enable`.
- [Win32_Battery class](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-battery) - Microsoft Learn: power source check.
- [Registry Redirector](https://learn.microsoft.com/en-us/windows/win32/winprog64/registry-redirector) - Microsoft Learn: a 32-bit process sees `HKLM\Software` through `Wow6432Node`, so registry reads use the 64-bit view.
- [Get-Tpm](https://learn.microsoft.com/en-us/powershell/module/trustedplatformmodule/get-tpm) - Microsoft Learn: TPM readiness.
- [Win32_Tpm class](https://learn.microsoft.com/en-us/windows/win32/secprov/win32-tpm) - Microsoft Learn: TPM version.
- [What's new in Windows 11, version 25H2](https://learn.microsoft.com/en-us/windows/whats-new/whats-new-windows-11-version-25h2) - Microsoft Learn: build 26200 boundary between the main and compatibility scripts.
- [Security identifiers](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/understand-security-identifiers) - Microsoft Learn: the High and System mandatory level SIDs (`S-1-16-12288`, `S-1-16-16384`) that the shared launcher checks for administrator rights.
- [Install PowerShell 7 on Windows](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows) - Microsoft Learn: PowerShell 7 installs side by side with Windows PowerShell 5.1, x64 and Arm64 packages only, and the winget and MSI commands the dependency check shows.
- [PowerShell Support Lifecycle](https://learn.microsoft.com/en-us/powershell/scripting/install/powershell-support-lifecycle) - Microsoft Learn: which PowerShell 7 releases are still supported, used for the dependency check's PowerShell 7 advice.

</details>

## License

MIT, see [LICENSE](LICENSE).
