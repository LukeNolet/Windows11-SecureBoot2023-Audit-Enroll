# Windows 11 UEFI Secure Boot 2023 Verification & Enrollment

![OS](https://img.shields.io/badge/OS-Windows%2011%2023H2%20%7C%2024H2%20%7C%2025H2-0078D4?logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20StrictMode%202.0-5391FE?logo=powershell)
![Encoding](https://img.shields.io/badge/Encoding-ASCII%20CRLF-2EA44F)
![Release](https://img.shields.io/badge/Release-v1.2.0-blue)

A standalone two-script Windows Command Script (`.cmd`) and Windows PowerShell 5.1 (`Set-StrictMode -Version 2.0`) toolkit for auditing Unified Extensible Firmware Interface (UEFI) Secure Boot readiness and enrolling the **`Windows UEFI CA 2023`** certificate authority without triggering BitLocker Platform Configuration Register 7 (`PCR[7]`) recovery prompts.

---

## Key Capabilities

* **Prompted User Account Control (UAC) Elevation:** Both scripts verify `net session` and prompt `[Y/N]` (60-second timeout defaulting to `No`) before requesting 64-bit Administrator elevation via `%WINDIR%\Sysnative`.
* **Standalone Read-Only Audit (`Check-SecureBoot2023.cmd`):** Inspects UEFI boot mode, Secure Boot enablement, `SetupMode == 0`, Trusted Platform Module (TPM) 2.0 readiness, enrolled `db` and Key Exchange Key (`KEK`) certificates, `HighConfidenceOptOut` policy, `Microsoft-Windows-TPM-WMI` Event IDs (`1795`, `1796`, `1801`, `1808`), and endpoint security interference without modifying firmware or chaining into enrollment.
* **Built-In BitLocker Suspension (`Update-SecureBoot.cmd`):** Detects active BitLocker Drive Encryption and prompts `[Y/N]` to suspend protection indefinitely (`manage-bde -protectors -disable %SystemDrive% -rc 0`) across multi-reboot firmware writes.
* **Bitwise Servicing Flag & HRESULT Decoder:** Merges bit `0x40` (`-bor 0x40`) into `HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot\AvailableUpdates`, triggers `\Microsoft\Windows\PI\Secure-Boot-Update`, and translates signed 32-bit `UEFICA2023Error` codes into actionable remediation steps.

---

## Quick Start

1. Copy the `scripts/` folder to a removable Universal Serial Bus (USB) drive.
2. On the running Windows 11 target device, run `scripts\Check-SecureBoot2023.cmd` and press `Y` at the `[Y/N]` UAC prompt.
3. If the audit reports **ACTION NEEDED** (missing `Windows UEFI CA 2023`), connect Alternating Current (AC) wall power and run `scripts\Update-SecureBoot.cmd`.
4. Approve the BitLocker suspension prompt (`Y`) and AC power confirmation (`Y`), then reboot the device (up to two reboots may be required on certain Original Equipment Manufacturer (OEM) firmware).
5. Re-run `scripts\Check-SecureBoot2023.cmd` to confirm both `2011` and `2023` certificates are active, then resume BitLocker:
   ```cmd
   manage-bde -protectors -enable %SystemDrive%
   ```

---

## Script Architecture & Pre-Flight Gates

| Script | Stage / Gate | Key Commands & Targets | Failure / Safety Behavior |
| :--- | :--- | :--- | :--- |
| **`Check-SecureBoot2023.cmd`** | `Stage 0` & `Checks 1–7` | `net session`, `Confirm-SecureBootUEFI`, `Get-SecureBootUEFI` (`db`, `KEK`, `SetupMode`), `Get-Tpm`, `HighConfidenceOptOut`, `TPM-WMI` (`1795/1796/1801/1808`), `SecurityCenter2` | Read-only audit; exits `0` (Ready), `4` (Blocker), `10` (Needs Update), or `20` (Staged) with BitLocker `PCR[7]` recovery warning. |
| **`Update-SecureBoot.cmd`** | `Stage 0` & `Checks 1–6` | `Get-BitLockerVolume`, `manage-bde -protectors -disable -rc 0`, `SetupMode == 0`, `SecureBootUpdates\*.bin`, `AvailableUpdates` (`-bor 0x40`), `schtasks /run` | Prompts `[Y/N]` to suspend BitLocker and confirm AC power; decodes signed 32-bit `UEFICA2023Error` codes into plain-English actions. |

---

## Prompt Timeouts & Exit Codes

| Prompt / Condition | Timeout | Default | Exit Code / Behavior |
| :--- | :--- | :--- | :--- |
| **UAC Elevation Prompt (Both Scripts)** | `60s` | `No` | Aborts cleanly with exit code `1` if declined or timed out. |
| **BitLocker Suspension (`Update-SecureBoot.cmd`)** | Interactive | None | `Y` runs `manage-bde -protectors -disable %SystemDrive% -rc 0`; `N` aborts with exit code `2`. |
| **AC Power Verification (`Update-SecureBoot.cmd`)** | Interactive | None | `Y` proceeds to NVRAM flag staging; `N` aborts with exit code `6`. |

---

## Execution Flow

```mermaid
flowchart TD
    A["Launch Check-SecureBoot2023.cmd"] --> B{"Is Admin?<br/>(net session)"}
    B -- "No" --> C["Prompt: Elevate via UAC? [Y/N]<br/>(60s timeout, default No)"]
    C -- "N / Timeout" --> Z1["Abort Cleanly (Exit 1)"]
    C -- "Y" --> D["Relaunch 64-bit Elevated (%WINDIR%\Sysnative)"]
    B -- "Yes" --> E["Checks 1-7: Audit UEFI, SetupMode, TPM 2.0,<br/>db/KEK Certs, OptOut Policy & TPM-WMI Events"]
    D --> E
    E -- "Exit 0" --> F["Ready for Deployment"]
    E -- "Exit 10 / 20" --> G["Display BitLocker PCR[7] Warning & Exit<br/>(Operator Runs Update-SecureBoot.cmd Separately)"]
    G --> H["Launch Update-SecureBoot.cmd<br/>Check 1/6: Prompt [Y/N] to Suspend BitLocker (-rc 0)"]
    H -- "N" --> Z2["Abort Cleanly (Exit 2)"]
    H -- "Y / Off" --> I["Checks 2-5: Verify User Mode, .bin Payloads,<br/>No Pending Reboot & AC Power [Y/N]"]
    I --> J["Check 6/6: Merge AvailableUpdates 0x40,<br/>Trigger Secure-Boot-Update & Reboot (1-2x)"]
```

---

## Official Microsoft Learn Documentation References

* [Registry key updates for Secure Boot: Windows devices with IT-managed updates](https://learn.microsoft.com/en-us/windows/security/hardware-security/secure-boot/secure-boot-registry-updates)
* [Troubleshooting Windows Boot Manager revocation and Secure Boot certificate updates](https://learn.microsoft.com/en-us/windows/security/hardware-security/secure-boot/troubleshooting-secure-boot-certificate-updates)
* [Windows Secure Boot Key Creation and Management Guidance](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance)
* [BitLocker PowerShell Module (`Get-BitLockerVolume`)](https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume)
* [manage-bde protectors Command-Line Reference](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-protectors)
* [SecureBoot PowerShell Module (`Confirm-SecureBootUEFI` / `Get-SecureBootUEFI`)](https://learn.microsoft.com/en-us/powershell/module/secureboot/)
* [Trusted Platform Module PowerShell Module (`Get-Tpm`)](https://learn.microsoft.com/en-us/powershell/module/trustedplatformmodule/get-tpm)
