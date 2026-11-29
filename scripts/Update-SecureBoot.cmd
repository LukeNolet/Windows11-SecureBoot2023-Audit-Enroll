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
    echo           Administrator privileges are required to suspend BitLocker,
    echo           stage AvailableUpdates, and trigger the Secure-Boot-Update task.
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
echo  Windows UEFI CA 2023 Secure Boot Key Enrollment
echo ============================================================================
echo.

:: ============================================================================
::  1. HARD GATE: BITLOCKER STATUS CHECK + BUILT-IN SUSPENSION PROMPT
:: ============================================================================
echo [CHECK 1/6] Checking BitLocker status on system drive (%SystemDrive%)...

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$active = $false; " ^
  "try { " ^
  "  Import-Module BitLocker -ErrorAction Stop; " ^
  "  $vol = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop; " ^
  "  if ($vol.ProtectionStatus -eq 'On' -or $vol.ProtectionStatus -eq 1) { $active = $true } " ^
  "} catch { " ^
  "  $bde = manage-bde -status $env:SystemDrive 2>&1 | Out-String; " ^
  "  if ($bde -match 'Protection On') { $active = $true } " ^
  "}; " ^
  "if ($active) { exit 2 } else { Write-Host '[PASS] BitLocker protection is OFF or SUSPENDED.' -ForegroundColor Green; exit 0 }"

set "BL_EXIT=%errorlevel%"
if "%BL_EXIT%"=="2" (
    echo.
    echo [WARNING] BitLocker Protection is ACTIVE on %SystemDrive%.
    echo           Modifying Secure Boot keys alters TPM PCR[7] and will trigger a
    echo           BitLocker Recovery Key prompt on reboot unless suspended first.
    echo.
    choice /C YN /N /M "Suspend BitLocker protection on %SystemDrive% now (stays suspended until re-enabled)? [Y/N]: "
    if errorlevel 2 (
        echo [ABORTED] BitLocker was left active. Re-run when ready to suspend.
        pause
        exit /b 2
    )
    manage-bde -protectors -disable %SystemDrive% -rc 0 >nul
    if %errorlevel% neq 0 (
        echo [ERROR] Failed to suspend BitLocker on %SystemDrive%.
        pause
        exit /b 2
    )
    echo [PASS] BitLocker suspended on %SystemDrive% until manually re-enabled.
)

:: ============================================================================
::  2. SANITY CHECK: SECURE BOOT STATE, SETUP MODE & EXISTING CERTIFICATES
:: ============================================================================
echo [CHECK 2/6] Verifying UEFI Secure Boot state, SetupMode, and existing keys...

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "Import-Module SecureBoot -ErrorAction SilentlyContinue; " ^
  "try { $sb = Confirm-SecureBootUEFI } catch { " ^
  "  Write-Host '[BLOCKED] Secure Boot is unsupported or system is booted in Legacy/CSM mode.' -ForegroundColor Red; exit 3 " ^
  "}; " ^
  "if (-not $sb) { " ^
  "  Write-Host '[BLOCKED] Secure Boot is currently DISABLED in UEFI firmware.' -ForegroundColor Red; exit 4 " ^
  "}; " ^
  "try { " ^
  "  $setupMode = (Get-SecureBootUEFI -Name SetupMode).Bytes[0]; " ^
  "  if ($setupMode -ne 0) { " ^
  "    Write-Host '[BLOCKED] UEFI Secure Boot is in SetupMode (SetupMode=1).' -ForegroundColor Red; exit 8 " ^
  "  } " ^
  "} catch { " ^
  "  Write-Host '[WARN] Could not query UEFI SetupMode variable; continuing...' -ForegroundColor Yellow " ^
  "}; " ^
  "try { " ^
  "  $dbBytes = (Get-SecureBootUEFI -Name db).Bytes; " ^
  "  $dbText  = [System.Text.Encoding]::ASCII.GetString($dbBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbBytes); " ^
  "  $has2011 = $dbText -match 'Microsoft Windows Production PCA 2011'; " ^
  "  $has2023 = $dbText -match 'Windows UEFI CA 2023'; " ^
  "  if ($has2011 -and $has2023) { " ^
  "    Write-Host '[SKIP] Device ALREADY has both the 2011 certificate and the 2023 key enrolled.' -ForegroundColor Cyan; exit 10 " ^
  "}; " ^
  "  Write-Host ('[PASS] Secure Boot ENABLED (User Mode). 2011 Cert: ' + $has2011 + ' | 2023 Key: ' + $has2023) -ForegroundColor Green; " ^
  "  exit 0 " ^
  "} catch { " ^
  "  Write-Host ('[WARN] Could not parse UEFI db variable: ' + $_.Exception.Message) -ForegroundColor Yellow; exit 0 " ^
  "}"

set "SB_EXIT=%errorlevel%"
if "%SB_EXIT%"=="3" (
    echo         Switch firmware from Legacy/CSM to UEFI mode before proceeding.
    pause
    exit /b 3
)
if "%SB_EXIT%"=="4" (
    echo         Enable Secure Boot in UEFI/BIOS settings before proceeding.
    pause
    exit /b 4
)
if "%SB_EXIT%"=="8" (
    echo         Restore factory default Secure Boot keys in UEFI/BIOS settings so
    echo         SetupMode returns to 0 (User Mode) before enrolling Microsoft keys.
    pause
    exit /b 8
)
if "%SB_EXIT%"=="10" (
    echo         No changes needed. Exiting cleanly.
    pause
    exit /b 0
)

:: ============================================================================
::  3. SANITY CHECK: SERVICING TASK & PAYLOAD BINARIES ON DISK
:: ============================================================================
echo [CHECK 3/6] Verifying Secure-Boot-Update task and servicing binaries...

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$task = Get-ScheduledTask -TaskPath '\Microsoft\Windows\PI\' -TaskName 'Secure-Boot-Update' -ErrorAction SilentlyContinue; " ^
  "if ($null -eq $task) { " ^
  "  Write-Host '[BLOCKED] Scheduled task \Microsoft\Windows\PI\Secure-Boot-Update is missing.' -ForegroundColor Red; exit 9 " ^
  "}; " ^
  "if ($task.State -eq 'Disabled') { " ^
  "  Write-Host '[BLOCKED] Scheduled task \Microsoft\Windows\PI\Secure-Boot-Update is DISABLED.' -ForegroundColor Red; exit 12 " ^
  "}; " ^
  "$sbDir = Join-Path $env:WINDIR 'System32\SecureBootUpdates'; " ^
  "$bins = @(Get-ChildItem -Path $sbDir -Filter '*.bin' -ErrorAction SilentlyContinue); " ^
  "if ($bins.Count -eq 0) { " ^
  "  Write-Host '[BLOCKED] No .bin update payloads found in C:\Windows\System32\SecureBootUpdates.' -ForegroundColor Red; exit 9 " ^
  "}; " ^
  "Write-Host ('[PASS] Servicing task ready (' + $task.State + ') and ' + $bins.Count + ' payload file(s) staged on disk.') -ForegroundColor Green; " ^
  "exit 0"

set "SRV_EXIT=%errorlevel%"
if "%SRV_EXIT%"=="9" (
    echo         This Windows installation lacks the required Secure Boot servicing
    echo         updates/binaries (C:\Windows\System32\SecureBootUpdates\*.bin).
    echo         Install current Windows Cumulative Updates, reboot, and retry.
    pause
    exit /b 9
)
if "%SRV_EXIT%"=="12" (
    echo         Enable the \Microsoft\Windows\PI\Secure-Boot-Update scheduled task first.
    pause
    exit /b 12
)

:: ============================================================================
::  4. SANITY CHECK: PENDING REBOOT STATE
:: ============================================================================
echo [CHECK 4/6] Checking for pending Windows reboots...

set "PENDING_REBOOT=0"
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending" >nul 2>&1 && set "PENDING_REBOOT=1"
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired" >nul 2>&1 && set "PENDING_REBOOT=1"

if "%PENDING_REBOOT%"=="1" (
    echo [BLOCKED] A Windows reboot is already pending from prior updates/drivers.
    echo           Reboot the device first so UEFI capsule/NVRAM queues are clear.
    echo.
    pause
    exit /b 5
) else (
    echo [PASS] No OS reboot pending.
)

:: ============================================================================
::  5. HUMAN ACCOUNTABILITY CHECK: AC POWER CONFIRMATION (YES / NO)
:: ============================================================================
echo.
echo [CHECK 5/6] Human Accountability Check - AC Power Verification
echo ----------------------------------------------------------------------------
echo  WARNING: Firmware/UEFI NVRAM variable writes occur during the next reboot.
echo           Losing power mid-write can corrupt UEFI boot variables.
echo           Confirm visually that the laptop is plugged into AC wall power.
echo ----------------------------------------------------------------------------
choice /C YN /N /M "Is this laptop physically plugged into AC power? [Y/N]: "
if errorlevel 2 (
    echo.
    echo [ABORTED] Plug the laptop into AC power and re-run this script.
    pause
    exit /b 6
)
echo [CONFIRMED] Operator confirmed AC power is connected.
echo.

:: ============================================================================
::  6. BITWISE MERGE 0x40 REGISTRY FLAG & TRIGGER SCHEDULED TASK
:: ============================================================================
echo [CHECK 6/6] Merging 0x40 update flag and triggering servicing task...
echo [STEP 1/3] Setting AvailableUpdates bit 0x40 (preserving existing servicing bits)...

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "try { " ^
  "  $sbPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'; " ^
  "  if (-not (Test-Path $sbPath)) { New-Item -Path $sbPath -Force | Out-Null }; " ^
  "  $curProp = Get-ItemProperty -Path $sbPath -Name 'AvailableUpdates' -ErrorAction SilentlyContinue; " ^
  "  $cur = if ($null -ne $curProp) { $curProp.AvailableUpdates } else { $null }; " ^
  "  $newVal = if ($null -ne $cur) { ([int]$cur) -bor 0x40 } else { 0x40 }; " ^
  "  New-ItemProperty -Path $sbPath -Name 'AvailableUpdates' -Value $newVal -PropertyType DWord -Force | Out-Null; " ^
  "  Write-Host ('[PASS] AvailableUpdates set to 0x{0:X}' -f $newVal) -ForegroundColor Green; " ^
  "  exit 0 " ^
  "} catch { " ^
  "  Write-Host ('[ERROR] Failed to write AvailableUpdates: ' + $_.Exception.Message) -ForegroundColor Red; " ^
  "  exit 7 " ^
  "}"
if %errorlevel% neq 0 (
    echo         Cause: Endpoint security Tamper Protection or registry ACLs blocked the write.
    pause
    exit /b 7
)

echo [STEP 2/3] Triggering \Microsoft\Windows\PI\Secure-Boot-Update scheduled task...
schtasks /run /tn "\Microsoft\Windows\PI\Secure-Boot-Update" >nul 2>&1
set "TASK_EXIT=%errorlevel%"
if "%TASK_EXIT%" neq "0" (
    echo [WARN] Scheduled task returned exit code %TASK_EXIT%.
    echo        Explanation: Task may already be running or queued; it will execute at next boot.
) else (
    echo [PASS] Scheduled task triggered successfully.
)

echo [STEP 3/3] Waiting 10 seconds to inspect immediate servicing status...
timeout /t 10 /nobreak >nul

:: ============================================================================
::  7. DIAGNOSTIC READOUT, OPT-OUT POLICY, TPM-WMI EVENTS & ERROR DECODER
:: ============================================================================
echo.
echo ============================================================================
echo  DIAGNOSTIC STATUS & ERROR CODE REPORT
echo ============================================================================

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$sbPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'; " ^
  "$servPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'; " ^
  "$availProp = Get-ItemProperty -Path $sbPath -Name 'AvailableUpdates' -ErrorAction SilentlyContinue; " ^
  "$avail = if ($null -ne $availProp) { $availProp.AvailableUpdates } else { $null }; " ^
  "$optProp = Get-ItemProperty -Path $sbPath -Name 'HighConfidenceOptOut' -ErrorAction SilentlyContinue; " ^
  "$optOut = if ($null -ne $optProp) { $optProp.HighConfidenceOptOut } else { $null }; " ^
  "$statProp = Get-ItemProperty -Path $servPath -Name 'UEFICA2023Status' -ErrorAction SilentlyContinue; " ^
  "$uefiStatus = if ($null -ne $statProp) { $statProp.UEFICA2023Status } else { $null }; " ^
  "$errProp = Get-ItemProperty -Path $servPath -Name 'UEFICA2023Error' -ErrorAction SilentlyContinue; " ^
  "$errCode = if ($null -ne $errProp) { $errProp.UEFICA2023Error } else { $null }; " ^
  "$evt1808 = Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-TPM-WMI'; Id=1801,1808} -MaxEvents 1 -ErrorAction SilentlyContinue; " ^
  "$availDisplay = if ($null -eq $avail -or [int]$avail -eq 0) { '0x0 (Cleared / Processed)' } elseif (([int]$avail -band 0x40) -ne 0) { ('0x{0:X} (Bit 0x40 Staged - Reboot Required)' -f [int]$avail) } else { ('0x{0:X} (0x40 Processed; other bits remain)' -f [int]$avail) }; " ^
  "Write-Host ('  AvailableUpdates Flag  : ' + $availDisplay); " ^
  "Write-Host ('  UEFICA2023Status       : ' + $(if ($uefiStatus) { $uefiStatus } else { 'Not yet reported (Pending Reboot)' })); " ^
  "if ($optOut -eq 1) { " ^
  "  Write-Host '  HighConfidenceOptOut   : 1 (Policy blocks automatic Windows Update deployment; manual trigger used)' -ForegroundColor Yellow " ^
  "}; " ^
  "if ($evt1808) { " ^
  "  $evtDesc = if ($evt1808.Id -eq 1808) {'2023 CA Update Completed'} else {'Update Staged / Pending Reboot'}; " ^
  "  Write-Host ('  Latest TPM-WMI Event   : Event ID ' + $evt1808.Id + ' (' + $evtDesc + ' at ' + $evt1808.TimeCreated + ')') -ForegroundColor Cyan " ^
  "}; " ^
  "if ($null -ne $errCode -and [int]$errCode -ne 0) { " ^
  "  $uErr = [BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$errCode), 0); " ^
  "  $hex = '0x{0:X8}' -f $uErr; " ^
  "  Write-Host ('  UEFICA2023Error Code   : ' + $hex + ' (Raw: ' + $errCode + ')') -ForegroundColor Red; " ^
  "  $desc = switch ($hex) { " ^
  "    '0x80070002' { 'FILE NOT FOUND: Required payload file (DBUpdate.bin) missing from C:\Windows\System32\SecureBootUpdates. Install latest Cumulative Update.' } " ^
  "    '0x80070005' { 'ACCESS DENIED: Firmware or Endpoint Security Tamper Protection blocked NVRAM/registry write access.' } " ^
  "    '0x80070013' { 'WRITE PROTECTED: UEFI NVRAM variable storage is locked or read-only in firmware settings.' } " ^
  "    '0x80070057' { 'INVALID PARAMETER: The UEFI firmware rejected the signed DB update payload structure. Usually requires an OEM BIOS/UEFI update.' } " ^
  "    '0x80070490' { 'ELEMENT NOT FOUND: Required KEK (Key Exchange Key) or baseline Secure Boot variable is missing from firmware.' } " ^
  "    '0x800705B4' { 'TIMEOUT: The UEFI firmware servicing call timed out before completing.' } " ^
  "    '0xC0000022' { 'STATUS_ACCESS_DENIED: Kernel/UEFI driver refused SetFirmwareEnvironmentVariable. Check BIOS Secure Boot lock or Tamper Protection.' } " ^
  "    '0xC00000BB' { 'STATUS_NOT_SUPPORTED: Motherboard UEFI firmware does not support runtime Secure Boot variable updates via OS.' } " ^
  "    '0xC000000D' { 'STATUS_INVALID_PARAMETER: Firmware rejected the signature format. Update OEM BIOS/UEFI first.' } " ^
  "    '0x800F081F' { 'CBS_E_SOURCE_MISSING: Windows servicing payload files for the 2023 CA certificate are missing from WinSxS. Install latest Cumulative Update.' } " ^
  "    default      { 'UNMAPPED ERROR: Check Event Viewer -> Windows Logs -> System (Source: TPM-WMI, Event IDs 1795, 1796, 1801, or 1803) for OEM firmware details.' } " ^
  "  }; " ^
  "  Write-Host ('  Detailed Explanation   : ' + $desc) -ForegroundColor Yellow " ^
  "} else { " ^
  "  Write-Host '  UEFICA2023Error Code   : 0x00000000 (No errors reported)' -ForegroundColor Green " ^
  "}"

echo.
echo ----------------------------------------------------------------------------
echo  NEXT STEPS:
echo  1. Reboot the laptop now while still connected to AC power.
echo  2. On many OEM models, TWO full reboots are required to commit NVRAM keys.
echo  3. Run Check-SecureBoot2023.cmd after rebooting to verify both keys exist.
echo  4. Re-enable BitLocker once provisioning completes:
echo     manage-bde -protectors -enable %SystemDrive%
echo ----------------------------------------------------------------------------
echo.
pause
