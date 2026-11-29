@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: Version: 1.2.0

:: ============================================================================
::  0. RESOLVE 64-BIT SYSTEM PATHS & PROMPTED UAC ELEVATION (Y/N)
:: ============================================================================
set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [WARNING] This script was NOT launched as Administrator.
    echo           Administrator privileges are required to inspect UEFI NVRAM,
    echo           BitLocker status, TPM 2.0, and system event logs.
    echo.
    choice /C YN /T 60 /D N /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N]: "
    if errorlevel 2 (
        echo.
        echo [ABORTED] Elevation declined or timed out. Right-click the script and select
        echo           "Run as administrator" when ready.
        pause
        exit /b 1
    )
    set "SCRIPT_PATH=%~f0"
    "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
      "Set-StrictMode -Version 2.0; try { $wd = Split-Path -Parent $env:SCRIPT_PATH; Start-Process -FilePath $env:SCRIPT_PATH -WorkingDirectory $wd -Verb RunAs } catch { exit 1 }"
    if %errorlevel% neq 0 (
        echo [ERROR] UAC elevation prompt was cancelled or failed.
        pause
        exit /b 1
    )
    exit /b 0
)

echo ============================================================================
echo  UEFI Secure Boot 2023, TPM 2.0, BitLocker ^& Security Readiness Audit
echo ============================================================================
echo.

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$ErrorActionPreference = 'Stop'; " ^
  "Import-Module SecureBoot -ErrorAction SilentlyContinue; " ^
  "$actionItems = New-Object System.Collections.Generic.List[string]; " ^
  "$blockerFound = $false; " ^
  "" ^
  "try { " ^
  "  $sbEnabled = Confirm-SecureBootUEFI; " ^
  "} catch { " ^
  "  Write-Host '[1/7] Secure Boot State   : UNSUPPORTED / LEGACY BIOS MODE' -ForegroundColor Red; " ^
  "  Write-Host ''; " ^
  "  Write-Host '============================================================================' -ForegroundColor Red; " ^
  "  Write-Host ' DEPLOYMENT BLOCKER: LEGACY BIOS / CSM MODE DETECTED' -ForegroundColor Red; " ^
  "  Write-Host '============================================================================' -ForegroundColor Red; " ^
  "  Write-Host 'REQUIRED REMEDIATION STEPS:' -ForegroundColor Yellow; " ^
  "  Write-Host '  1. Reboot into UEFI/BIOS Setup.' -ForegroundColor White; " ^
  "  Write-Host '  2. Disable Legacy Support / CSM and set Boot Mode to UEFI Native.' -ForegroundColor White; " ^
  "  Write-Host '  3. Enable Secure Boot, save changes, and reboot.' -ForegroundColor White; " ^
  "  Write-Host '  4. If OS disk is MBR, convert with mbr2gpt /convert /allowFullOS or re-image.' -ForegroundColor Gray; " ^
  "  exit 1 " ^
  "} " ^
  "if ($sbEnabled) { " ^
  "  Write-Host '[1/7] Secure Boot State   : ENABLED' -ForegroundColor Green " ^
  "} else { " ^
  "  Write-Host '[1/7] Secure Boot State   : DISABLED IN UEFI FIRMWARE' -ForegroundColor Red; " ^
  "  $blockerFound = $true; " ^
  "  $actionItems.Add('ENABLE SECURE BOOT: Reboot into UEFI/BIOS Setup -> Security/Boot -> set Secure Boot to Enabled -> Save & Exit.') " ^
  "} " ^
  "" ^
  "try { " ^
  "  $setupMode = (Get-SecureBootUEFI -Name SetupMode).Bytes[0]; " ^
  "  if ($setupMode -eq 0) { " ^
  "    Write-Host '[2/7] UEFI Firmware Mode  : User/Deployed Mode (SetupMode = 0 - Ready)' -ForegroundColor Green " ^
  "  } else { " ^
  "    Write-Host '[2/7] UEFI Firmware Mode  : Setup Mode (SetupMode = 1 - Keys Unprovisioned)' -ForegroundColor Red; " ^
  "    $blockerFound = $true; " ^
  "    $actionItems.Add('RESTORE FACTORY SECURE BOOT KEYS: Firmware is in SetupMode (1). Enter UEFI/BIOS -> Secure Boot -> select Restore Factory Keys / Install Default Secure Boot Keys -> Save & Reboot.') " ^
  "  } " ^
  "} catch { " ^
  "  Write-Host '[2/7] UEFI Firmware Mode  : Unable to query SetupMode variable' -ForegroundColor Yellow " ^
  "} " ^
  "" ^
  "try { " ^
  "  $tpm = Get-Tpm -ErrorAction Stop; " ^
  "  if ($tpm.TpmPresent -and $tpm.TpmReady) { " ^
  "    Write-Host '[3/7] TPM 2.0 Readiness   : PRESENT & READY' -ForegroundColor Green " ^
  "  } elseif ($tpm.TpmPresent -and -not $tpm.TpmReady) { " ^
  "    Write-Host '[3/7] TPM 2.0 Readiness   : PRESENT BUT NOT INITIALIZED (TpmReady = False)' -ForegroundColor Yellow; " ^
  "    $actionItems.Add('INITIALIZE TPM 2.0: Run Initialize-Tpm in elevated PowerShell or clear/enable TPM in BIOS before Autopilot Pre-Provisioning.') " ^
  "  } else { " ^
  "    Write-Host '[3/7] TPM 2.0 Readiness   : NOT DETECTED OR DISABLED IN BIOS' -ForegroundColor Red; " ^
  "    $blockerFound = $true; " ^
  "    $actionItems.Add('ENABLE TPM 2.0: Enter UEFI/BIOS -> Security -> enable TPM 2.0 firmware module.') " ^
  "  } " ^
  "} catch { " ^
  "  Write-Host '[3/7] TPM 2.0 Readiness   : Unable to query TPM status' -ForegroundColor Yellow " ^
  "} " ^
  "" ^
  "$has2011 = $false; $has2023 = $false; " ^
  "try { " ^
  "  $dbBytes = (Get-SecureBootUEFI -Name db).Bytes; " ^
  "  $dbText  = [System.Text.Encoding]::ASCII.GetString($dbBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbBytes); " ^
  "  $has2011 = $dbText -match 'Microsoft Windows Production PCA 2011'; " ^
  "  $has2023 = $dbText -match 'Windows UEFI CA 2023'; " ^
  "  Write-Host '[4/7] Enrolled UEFI DB Certificates (Boot Trust):'; " ^
  "  Write-Host ('      - 2011 Cert (Microsoft Windows Production PCA 2011) : ' + $(if ($has2011) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($has2011) {'Green'} else {'Yellow'}); " ^
  "  Write-Host ('      - 2023 Key  (Windows UEFI CA 2023)                  : ' + $(if ($has2023) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($has2023) {'Green'} else {'Yellow'}); " ^
  "} catch { " ^
  "  Write-Host ('[4/7] Enrolled UEFI DB Certificates: ERROR reading db (' + $_.Exception.Message + ')') -ForegroundColor Red; " ^
  "  exit 3 " ^
  "} " ^
  "" ^
  "try { " ^
  "  $kekBytes = (Get-SecureBootUEFI -Name KEK).Bytes; " ^
  "  $kekText  = [System.Text.Encoding]::ASCII.GetString($kekBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($kekBytes); " ^
  "  $kek2011  = $kekText -match 'Microsoft Corporation KEK CA 2011'; " ^
  "  $kek2023  = $kekText -match 'Microsoft Corporation KEK 2K CA 2023'; " ^
  "  Write-Host '[5/7] Enrolled UEFI KEK Certificates (Update Authority):'; " ^
  "  Write-Host ('      - 2011 KEK  (Microsoft Corporation KEK CA 2011)     : ' + $(if ($kek2011) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($kek2011) {'Green'} else {'Yellow'}); " ^
  "  Write-Host ('      - 2023 KEK  (Microsoft Corporation KEK 2K CA 2023)  : ' + $(if ($kek2023) {'PRESENT'} else {'MISSING (OEM BIOS update may be needed later)'})) -ForegroundColor $(if ($kek2023) {'Green'} else {'DarkYellow'}); " ^
  "} catch { " ^
  "  Write-Host '[5/7] Enrolled UEFI KEK Certificates: Unable to query KEK variable' -ForegroundColor Yellow " ^
  "} " ^
  "" ^
  "$sbPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'; " ^
  "$servPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'; " ^
  "$availProp = Get-ItemProperty -Path $sbPath -Name 'AvailableUpdates' -ErrorAction SilentlyContinue; " ^
  "$avail = if ($null -ne $availProp) { $availProp.AvailableUpdates } else { $null }; " ^
  "$optProp = Get-ItemProperty -Path $sbPath -Name 'HighConfidenceOptOut' -ErrorAction SilentlyContinue; " ^
  "$optOut = if ($null -ne $optProp) { $optProp.HighConfidenceOptOut } else { $null }; " ^
  "$statProp = Get-ItemProperty -Path $servPath -Name 'UEFICA2023Status' -ErrorAction SilentlyContinue; " ^
  "$status = if ($null -ne $statProp) { $statProp.UEFICA2023Status } else { $null }; " ^
  "$errProp = Get-ItemProperty -Path $servPath -Name 'UEFICA2023Error' -ErrorAction SilentlyContinue; " ^
  "$err = if ($null -ne $errProp) { $errProp.UEFICA2023Error } else { $null }; " ^
  "$isStaged = ($null -ne $avail -and (([int]$avail -band 0x40) -ne 0)) -or ($status -eq 'InProgress'); " ^
  "$fwBlockEvent = Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-TPM-WMI'; Id=1795,1796,1801} -MaxEvents 1 -ErrorAction SilentlyContinue; " ^
  "$fwInfoEvent  = Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-TPM-WMI'; Id=1801,1808} -MaxEvents 1 -ErrorAction SilentlyContinue; " ^
  "" ^
  "Write-Host '[6/7] Servicing Policy, Status & Firmware Event History:'; " ^
  "Write-Host ('      - UEFICA2023Status     : ' + $(if ($status) {$status} else {'NotStarted'})); " ^
  "Write-Host ('      - AvailableUpdates     : ' + $(if ($null -ne $avail) {'0x{0:X}' -f ([int]$avail)} else {'Not Set'})); " ^
  "if ($optOut -eq 1) { " ^
  "  Write-Host '      - HighConfidenceOptOut : 1 (Automatic Windows Update deployment opted out via policy)' -ForegroundColor Yellow " ^
  "} else { " ^
  "  Write-Host '      - HighConfidenceOptOut : Not Set / Enabled (0)' -ForegroundColor Green " ^
  "}; " ^
  "if ($fwInfoEvent) { " ^
  "  $evtNote = if ($fwInfoEvent.Id -eq 1808) {'2023 CA Update Completed'} else {'Update Staged / Pending Reboot'}; " ^
  "  Write-Host ('      - Latest TPM-WMI Event : Event ID ' + $fwInfoEvent.Id + ' (' + $evtNote + ' at ' + $fwInfoEvent.TimeCreated + ')') -ForegroundColor Cyan " ^
  "}; " ^
  "if ($null -ne $err -and [int]$err -ne 0) { " ^
  "  $uErr = [BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$err), 0); " ^
  "  $hexErr = '0x{0:X8}' -f $uErr; " ^
  "  Write-Host ('      - Last Error Code      : ' + $hexErr) -ForegroundColor Red; " ^
  "  $actionItems.Add('RESOLVE SERVICING ERROR (' + $hexErr + '): Previous Secure Boot update failed. Install latest OEM BIOS/UEFI firmware and Windows Cumulative Update, then run Update-SecureBoot.cmd.') " ^
  "} " ^
  "if ($fwBlockEvent -and $fwBlockEvent.Id -ne 1801) { " ^
  "  Write-Host ('      - Firmware Block Event : Event ID ' + $fwBlockEvent.Id + ' logged at ' + $fwBlockEvent.TimeCreated) -ForegroundColor Yellow; " ^
  "  $actionItems.Add('CHECK OEM BIOS FIRMWARE (Event ID ' + $fwBlockEvent.Id + '): Firmware rejected or locked an NVRAM write. Flash the latest OEM BIOS/UEFI firmware package first.') " ^
  "} " ^
  "" ^
  "$avList = New-Object System.Collections.Generic.List[string]; " ^
  "try { " ^
  "  $scAv = Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop; " ^
  "  foreach ($a in $scAv) { " ^
  "    if ($a.displayName -and $a.displayName -ne 'Windows Defender') { $avList.Add($a.displayName) } " ^
  "  } " ^
  "} catch { }; " ^
  "$tpProp = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Features' -Name 'TamperProtection' -ErrorAction SilentlyContinue; " ^
  "$tpVal = if ($null -ne $tpProp) { $tpProp.TamperProtection } else { $null }; " ^
  "$tpOn = ($tpVal -eq 5 -or $tpVal -eq 1); " ^
  "Write-Host '[7/7] Endpoint Security & Tamper Protection Check:'; " ^
  "if ($avList.Count -gt 0) { " ^
  "  Write-Host ('      - Third-Party AV/EDR : DETECTED (' + ($avList -join ', ') + ')') -ForegroundColor Yellow " ^
  "} else { " ^
  "  Write-Host '      - Third-Party AV/EDR : None detected' -ForegroundColor Green " ^
  "}; " ^
  "Write-Host ('      - Defender Tamper Prot: ' + $(if ($tpOn) {'ENABLED'} else {'Off / Not Enforced'})); " ^
  "" ^
  "Write-Host ''; " ^
  "Write-Host '============================================================================'; " ^
  "$exitCode = 0; " ^
  "if ($blockerFound) { " ^
  "  Write-Host ' FINAL VERDICT: NOT READY - Hardware/Firmware blockers must be fixed first.' -ForegroundColor Red; " ^
  "  $exitCode = 4 " ^
  "} elseif ($has2011 -and $has2023) { " ^
  "  Write-Host ' FINAL VERDICT: READY FOR DEPLOYMENT - Both 2011 and 2023 keys are active.' -ForegroundColor Green; " ^
  "  $exitCode = 0 " ^
  "} elseif (-not $has2011 -and $has2023) { " ^
  "  Write-Host ' FINAL VERDICT: 2023 KEY ACTIVE - Device has 2023 key (2011 cert absent).' -ForegroundColor Cyan; " ^
  "  $exitCode = 0 " ^
  "} elseif ($isStaged) { " ^
  "  Write-Host ' FINAL VERDICT: UPDATE STAGED - Reboot required to commit the 2023 key.' -ForegroundColor Cyan; " ^
  "  $actionItems.Add('REBOOT TO APPLY STAGED KEY: The 0x40 update is already queued. Connect AC power, ensure BitLocker is suspended/off, and reboot (some models require 2 reboots).'); " ^
  "  $exitCode = 20 " ^
  "} else { " ^
  "  Write-Host ' FINAL VERDICT: ACTION NEEDED - Missing 2023 key (Only 2011 cert present).' -ForegroundColor Yellow; " ^
  "  $actionItems.Add('ENROLL 2023 SECURE BOOT KEY: Connect AC power and run Update-SecureBoot.cmd manually, then reboot (up to 2 times) before Autopilot Pre-Provisioning.'); " ^
  "  $exitCode = 10 " ^
  "} " ^
  "Write-Host '============================================================================'; " ^
  "" ^
  "if ($avList.Count -gt 0 -and ($exitCode -eq 10 -or $exitCode -eq 20)) { " ^
  "  Write-Host ''; " ^
  "  Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow; " ^
  "  Write-Host (' [!] ENDPOINT SECURITY INTERFERENCE WARNING: ' + ($avList -join ', ')) -ForegroundColor Yellow; " ^
  "  Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow; " ^
  "  Write-Host '  Third-party Endpoint Security / Tamper Protection can block writes to' -ForegroundColor White; " ^
  "  Write-Host '  HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot or UEFI NVRAM variables,' -ForegroundColor White; " ^
  "  Write-Host '  resulting in error 0x80070005 / 0xC0000022.' -ForegroundColor White; " ^
  "  Write-Host '  ACTION: If Update-SecureBoot.cmd fails with Access Denied, temporarily' -ForegroundColor Gray; " ^
  "  Write-Host '          disable Tamper Protection in your management console or enroll' -ForegroundColor Gray; " ^
  "  Write-Host '          the 2023 key BEFORE installing endpoint security/management agents.' -ForegroundColor Gray; " ^
  "  Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow " ^
  "} " ^
  "" ^
  "if ($actionItems.Count -gt 0) { " ^
  "  Write-Host ''; " ^
  "  Write-Host 'REQUIRED PREPARATION STEPS BEFORE DEPLOYMENT:' -ForegroundColor Yellow; " ^
  "  $i = 1; " ^
  "  foreach ($item in $actionItems) { " ^
  "    Write-Host ('  ' + $i + '. ' + $item) -ForegroundColor White; " ^
  "    $i++ " ^
  "  } " ^
  "} " ^
  "exit $exitCode"

set "AUDIT_EXIT=%errorlevel%"

:: ============================================================================
::  BITLOCKER CHECK WHEN DEVICE IS READY FOR OR PENDING CERTIFICATE UPDATE
:: ============================================================================
if "%AUDIT_EXIT%"=="10" goto :CHECK_BITLOCKER
if "%AUDIT_EXIT%"=="20" goto :CHECK_BITLOCKER
goto :END

:CHECK_BITLOCKER
echo.
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$blActive = $false; " ^
  "$blDetail = 'Unknown'; " ^
  "try { " ^
  "  Import-Module BitLocker -ErrorAction Stop; " ^
  "  $vol = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop; " ^
  "  if ($vol.ProtectionStatus -eq 'On' -or $vol.ProtectionStatus -eq 1) { " ^
  "    $blActive = $true; $blDetail = [string]$vol.VolumeStatus " ^
  "  } else { " ^
  "    $blDetail = [string]$vol.VolumeStatus + ' / Protection: ' + [string]$vol.ProtectionStatus " ^
  "  } " ^
  "} catch { " ^
  "  $bde = manage-bde -status $env:SystemDrive 2>&1 | Out-String; " ^
  "  if ($bde -match 'Protection On') { $blActive = $true; $blDetail = 'Protection On (manage-bde)' } " ^
  "  elseif ($bde -match 'Protection Off') { $blDetail = 'Protection Off/Suspended (manage-bde)' } " ^
  "} " ^
  "if ($blActive) { " ^
  "  Write-Host '****************************************************************************' -ForegroundColor Red; " ^
  "  Write-Host '  [!] CRITICAL WARNING: BITLOCKER IS CURRENTLY ACTIVE ON DRIVE ' -NoNewline -ForegroundColor White -BackgroundColor Red; " ^
  "  Write-Host ($env:SystemDrive + '  ') -ForegroundColor White -BackgroundColor Red; " ^
  "  Write-Host '****************************************************************************' -ForegroundColor Red; " ^
  "  Write-Host ('  Status Detected : ' + $blDetail) -ForegroundColor Yellow; " ^
  "  Write-Host ''; " ^
  "  Write-Host '  ACTION REQUIRED:' -ForegroundColor Yellow; " ^
  "  Write-Host '  Run Update-SecureBoot.cmd (it includes a built-in prompt to suspend' -ForegroundColor White; " ^
  "  Write-Host '  BitLocker automatically before staging the 2023 certificate).' -ForegroundColor White; " ^
  "  Write-Host ''; " ^
  "  Write-Host '  CONSEQUENCES OF IGNORING THIS WARNING:' -ForegroundColor Red; " ^
  "  Write-Host '  1. BitLocker seals its Volume Master Key against TPM PCR[7] (Secure Boot' -ForegroundColor Gray; " ^
  "  Write-Host '     configuration and UEFI db/KEK state).' -ForegroundColor Gray; " ^
  "  Write-Host '  2. Writing the Windows UEFI CA 2023 certificate alters the UEFI db' -ForegroundColor Gray; " ^
  "  Write-Host '     measurement in PCR[7] on the next boot.' -ForegroundColor Gray; " ^
  "  Write-Host '  3. Windows will lock the OS drive and force a 48-digit BitLocker' -ForegroundColor Gray; " ^
  "  Write-Host '     Recovery Key prompt at startup.' -ForegroundColor Gray; " ^
  "  Write-Host '  4. If the device has not yet completed MDM / Entra ID key escrow (such as' -ForegroundColor Gray; " ^
  "  Write-Host '     during Audit Mode or pre-provisioning), NO recovery key will exist in' -ForegroundColor Gray; " ^
  "  Write-Host '     escrow, resulting in permanent data loss and a full OS re-image.' -ForegroundColor Gray; " ^
  "  Write-Host '****************************************************************************' -ForegroundColor Red; " ^
  "} else { " ^
  "  Write-Host ('[BITLOCKER CHECK] Safe to proceed: BitLocker is OFF or SUSPENDED (' + $blDetail + ').') -ForegroundColor Green " ^
  "}"

:END
echo.
pause
