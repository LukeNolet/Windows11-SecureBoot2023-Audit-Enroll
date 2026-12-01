# Secure Boot 2023 Certificate Audit and Enrollment for Windows 10 and Windows 11

![OS](https://img.shields.io/badge/OS-Windows%2010%20%7C%20Windows%2011-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/Windows%20PowerShell-5.1-5391FE?logo=powershell)
![Release](https://img.shields.io/badge/Release-v4.2.0-blue)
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

## Exit codes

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
| `6` | | Cancelled (mode, power, `APPLY` or `SUSPEND` prompt) | |
| `7` | | Registry write blocked (permissions or security software) | |
| `8` | | Firmware in Setup Mode (restore factory keys) | |
| `9` | | Scheduled task or 2023 update files missing (install Windows updates) | |
| `10` | Action needed | | |
| `11` | Wrong script for this Windows version | Wrong script for this Windows version | |
| `12` | | Secure-Boot-Update task disabled | |
| `20` | Update staged, restart needed | | |

---

## Legacy BIOS (CSM) PCs

Secure Boot only works when the PC boots in UEFI mode, and UEFI boot needs a GPT system
disk. `legacy-bios\Check-LegacyBios-UefiReadiness.cmd` is read-only. It checks the boot
mode, the Windows version, the system disk layout, runs `mbr2gpt /validate /allowFullOS`
(validation only), checks BitLocker, and lists the steps:

1. Back up. Suspend BitLocker if it is on.
2. `mbr2gpt /convert /allowFullOS` (cannot be undone; the disk then boots only in UEFI mode).
3. In firmware setup, set the boot mode to UEFI, turn CSM off and turn Secure Boot on.
4. Delete and recreate the BitLocker protectors, then resume BitLocker.
5. Run the Secure Boot check script.

The script never converts the disk itself.

---

## Switches, logs and running indicator

| Switch | Effect |
| :--- | :--- |
| `/NonInteractive` | No prompts or pauses. The update script then runs its read-only checks and stops before any change |
| `/NoLog` | Do not write a log file |
| `/NoWT` | Stay in the current console instead of reopening in Windows Terminal |
| `/AllowScroll` | Keep normal scrollback during the run |
| `/ForcePS5` | Use Windows PowerShell 5.1 (these scripts always do) |
| `/?` | Show usage |

* **Log file:** written to a `logs` folder next to the script, or
  `%PUBLIC%\Documents\SecureBoot2023-Logs` if that folder is not writable.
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

## For developers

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
* AI assistants: read [GEMINI.md](GEMINI.md) before changing anything.

---

## Sources

- [Registry key updates for Secure Boot: Windows devices with IT-managed updates](https://support.microsoft.com/en-us/topic/registry-key-updates-for-secure-boot-windows-devices-with-it-managed-updates-a7be69c9-4634-42e1-9ca1-df06f43f360d) - Microsoft Support: `AvailableUpdates` bits, servicing registry values, task name.
- [Windows Secure Boot key creation and management guidance](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance) - Microsoft Learn: db, KEK and certificate names.
- [MBR2GPT.EXE](https://learn.microsoft.com/en-us/windows/deployment/mbr-to-gpt) - Microsoft Learn: Legacy BIOS check, `/validate /allowFullOS`, disk requirements, return codes, BitLocker protector steps.
- [SecureBoot module](https://learn.microsoft.com/en-us/powershell/module/secureboot/) - Microsoft Learn: `Confirm-SecureBootUEFI`, `Get-SecureBootUEFI`.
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

## License

MIT, see [LICENSE](LICENSE).
