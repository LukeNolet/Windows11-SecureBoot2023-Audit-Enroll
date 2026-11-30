@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: Version: 3.1.0
:: Target : Windows 10 (1507-22H2 / LTSC / ESU) & Windows 11 (21H2-24H2) [Builds 10240-26199]
:: Role   : UEFI Secure Boot 2023 Certificate Enrollment Orchestrator (Compatibility Standalone)

:: ============================================================================
::  0. RESOLVE 64-BIT SYSTEM PATHS, ADMIN CHECK & AUTO WINDOWS TERMINAL LAUNCH
:: ============================================================================
set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"
set "SCRIPT_PATH=%~f0"
set "WT_TITLE=Windows 10/11 (<=24H2) Secure Boot 2023 Enrollment (v3.1.0)"

set "IS_ADMIN=0"
"%SYS_DIR%\fltmc.exe" >nul 2>&1
if not errorlevel 1 set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto ADMIN_OK

"%SYS_DIR%\whoami.exe" /groups 2>nul | "%SYS_DIR%\findstr.exe" /C:"S-1-5-16-12288" >nul 2>&1
if not errorlevel 1 set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto ADMIN_OK

echo [WARNING] This script was NOT launched as Administrator.
echo           Administrator privileges are required to suspend BitLocker,
echo           stage AvailableUpdates, and trigger the Secure-Boot-Update task.
echo.
"%SYS_DIR%\choice.exe" /C YN /T 60 /D N /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (60s, default No): "
if errorlevel 2 (
    echo.
    echo [ABORTED] Elevation declined or timed out. Right-click the script and select
    echo           "Run as administrator" when ready.
    pause
    exit /b 1
)
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "Set-StrictMode -Version 2.0; try { $q = [char]34; $cmd = Join-Path ([Environment]::SystemDirectory) 'cmd.exe'; $wd = [System.IO.Path]::GetDirectoryName($env:SCRIPT_PATH); $arg = '/d /c call ' + $q + $env:SCRIPT_PATH + $q; Start-Process -FilePath $cmd -ArgumentList $arg -WorkingDirectory $wd -Verb RunAs } catch { exit 1 }"
if errorlevel 1 (
    echo [ERROR] UAC elevation prompt was cancelled or failed.
    pause
    exit /b 1
)
exit /b 0

:ADMIN_OK
if defined WT_SESSION goto LAUNCH_PAYLOAD
if defined SB_WT_LAUNCHED goto LAUNCH_PAYLOAD

set "WT_EXE="
if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe" set "WT_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe"
if not defined WT_EXE if exist "%ProgramFiles%\Windows Terminal\wt.exe" set "WT_EXE=%ProgramFiles%\Windows Terminal\wt.exe"
if not defined WT_EXE (
    for /f "delims=" %%I in ('"%SYS_DIR%\where.exe" wt.exe 2^>nul') do if not defined WT_EXE set "WT_EXE=%%I"
)
if not defined WT_EXE goto LAUNCH_PAYLOAD

set "SB_WT_LAUNCHED=1"
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "Set-StrictMode -Version 2.0; try { $q = [char]34; $cmd = Join-Path ([Environment]::SystemDirectory) 'cmd.exe'; $wd = [System.IO.Path]::GetDirectoryName($env:SCRIPT_PATH); $wdWt = $wd; if ($wdWt.EndsWith('\')) { $wdWt = $wdWt + '.' }; $wdWt = $wdWt.Replace(';', '\;'); $wtPath = $env:SCRIPT_PATH.Replace(';', '\;'); $arg = '-w new new-tab --title ' + $q + $env:WT_TITLE + $q + ' -d ' + $q + $wdWt + $q + ' -- ' + $q + $cmd + $q + ' /d /c call ' + $q + $wtPath + $q; Start-Process -FilePath $env:WT_EXE -ArgumentList $arg } catch { exit 1 }"
if not errorlevel 1 exit /b 0
echo [INFO] Unable to launch Windows Terminal; continuing in current console host.

:LAUNCH_PAYLOAD
title %WT_TITLE%
:: Execute embedded Windows PowerShell 5.1 payload directly in memory (zero temp files)
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "$raw = [System.IO.File]::ReadAllText($env:SCRIPT_PATH); $m = '::___' + 'PS_BEGIN___'; $i = $raw.IndexOf($m); if ($i -lt 0) { exit 99 }; & ([scriptblock]::Create($raw.Substring($i + $m.Length)))"
set "UPD_EXIT=%ERRORLEVEL%"
if "%UPD_EXIT%"=="99" (
    echo [ERROR] Embedded PowerShell payload marker not found.
    pause
)
exit /b %UPD_EXIT%

::___PS_BEGIN___
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$VerbosePreference = 'SilentlyContinue'
$global:ProgressPreference = 'SilentlyContinue'

# ============================================================================
#  SESSION-ONLY CONSOLE SAFETY (ZERO REGISTRY / POWER-PLAN MODIFICATIONS)
# ============================================================================
if (-not ('SBUpdateCompatNative.ConsoleGuard' -as [type])) {
    $consoleGuardCs = @'
using System;
using System.Runtime.InteropServices;
namespace SBUpdateCompatNative {
    public static class ConsoleGuard {
        private const uint ES_CONTINUOUS          = 0x80000000;
        private const uint ES_SYSTEM_REQUIRED     = 0x00000001;
        private const uint ES_DISPLAY_REQUIRED    = 0x00000002;
        private const int  STD_INPUT_HANDLE       = -10;
        private const uint ENABLE_QUICK_EDIT_MODE = 0x0040;
        private const uint ENABLE_EXTENDED_FLAGS  = 0x0080;

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern uint SetThreadExecutionState(uint esFlags);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr GetStdHandle(int nStdHandle);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool GetConsoleMode(IntPtr hConsoleHandle, out uint lpMode);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool SetConsoleMode(IntPtr hConsoleHandle, uint dwMode);

        public static bool PreventSleep() {
            return SetThreadExecutionState(ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED) != 0;
        }

        public static void RestoreSleep() {
            SetThreadExecutionState(ES_CONTINUOUS);
        }

        public static bool DisableQuickEdit(out uint originalMode) {
            originalMode = 0;
            IntPtr hIn = GetStdHandle(STD_INPUT_HANDLE);
            if (hIn == IntPtr.Zero || hIn == new IntPtr(-1)) { return false; }
            if (!GetConsoleMode(hIn, out originalMode)) { return false; }
            uint newMode = (originalMode & ~ENABLE_QUICK_EDIT_MODE) | ENABLE_EXTENDED_FLAGS;
            return SetConsoleMode(hIn, newMode);
        }

        public static void RestoreConsoleMode(uint originalMode) {
            IntPtr hIn = GetStdHandle(STD_INPUT_HANDLE);
            if (hIn == IntPtr.Zero || hIn == new IntPtr(-1)) { return; }
            SetConsoleMode(hIn, originalMode);
        }
    }
}
'@
    Add-Type -TypeDefinition $consoleGuardCs -ErrorAction Stop
}

$script:IsWindowsTerminal = -not [string]::IsNullOrEmpty($env:WT_SESSION)
$script:ExitCode = 0

function Set-TerminalProgress {
    param(
        [int]$State,
        [int]$Percent = 0
    )
    if (-not $script:IsWindowsTerminal) { return }
    try {
        [Console]::Write(([char]27) + ']9;4;' + $State + ';' + $Percent + ([char]7))
    } catch { }
}

function Wait-ExitConfirmation {
    try {
        if ([Console]::IsInputRedirected) { return }
    } catch { return }

    Write-Host ''
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor DarkGray
    Write-Host 'Press ENTER (or ESC) to close this window...' -ForegroundColor White -NoNewline
    try {
        Start-Sleep -Milliseconds 250
        while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
        while ($true) {
            $key = [Console]::ReadKey($true)
            if ($key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Escape) { break }
        }
        Write-Host ''
    } catch {
        try { Read-Host '' | Out-Null } catch { }
    }
}

function Read-YesNoPrompt {
    param([string]$Prompt)
    while ($true) {
        $ans = Read-Host -Prompt ($Prompt + ' [Y/N]')
        if ($null -eq $ans) { return $false }
        $t = $ans.Trim().ToUpperInvariant()
        if ($t -eq 'Y' -or $t -eq 'YES') { return $true }
        if ($t -eq 'N' -or $t -eq 'NO')  { return $false }
        Write-Host '  Please enter Y or N.' -ForegroundColor Yellow
    }
}

function Get-RegValueSafe {
    param(
        [string]$Path,
        [string]$Name
    )
    try {
        $item = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop
        if ($null -ne $item -and ($item.PSObject.Properties.Name -contains $Name)) {
            return $item.$Name
        }
    } catch { }
    return $null
}

function ConvertTo-UInt32Safe {
    param($Value)
    if ($null -eq $Value) { return $null }
    if ($Value -is [uint32]) { return $Value }
    try {
        return [BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$Value), 0)
    } catch {
        try { return [uint32]$Value } catch { return $null }
    }
}

function Format-AvailableUpdatesFlags {
    param([uint32]$Mask)
    $flags = New-Object System.Collections.Generic.List[string]
    if (($Mask -band 0x0004) -ne 0) { $flags.Add('0x0004=KEK2023') }
    if (($Mask -band 0x0040) -ne 0) { $flags.Add('0x0040=WinUEFICA2023') }
    if (($Mask -band 0x0100) -ne 0) { $flags.Add('0x0100=BootMgr2023') }
    if (($Mask -band 0x0800) -ne 0) { $flags.Add('0x0800=OptROMCA2023') }
    if (($Mask -band 0x1000) -ne 0) { $flags.Add('0x1000=3PUEFICA2023') }
    if (($Mask -band 0x4000) -ne 0) { $flags.Add('0x4000=CondModifier') }
    if (($Mask -band 0x0002) -ne 0) { $flags.Add('0x0002=DBX_UPDATE') }
    if (($Mask -band 0x0080) -ne 0) { $flags.Add('0x0080=REVOKE_PCA2011') }
    if (($Mask -band 0x0200) -ne 0) { $flags.Add('0x0200=SVN_UPDATE') }
    if (($Mask -band 0x0400) -ne 0) { $flags.Add('0x0400=SBAT_UPDATE') }
    if ($flags.Count -eq 0) { return 'None' }
    return ($flags -join ', ')
}

function Get-SecureBootErrorDescription {
    param([string]$HexCode)
    switch ($HexCode) {
        '0x80070002' { return 'FILE NOT FOUND: Required payload file missing from C:\Windows\System32\SecureBootUpdates. Install latest Cumulative Update.' }
        '0x80070005' { return 'ACCESS DENIED: Firmware or Endpoint Security Tamper Protection blocked NVRAM/registry write access.' }
        '0x80070013' { return 'WRITE PROTECTED: UEFI NVRAM variable storage is locked or read-only in firmware settings.' }
        '0x80070057' { return 'INVALID PARAMETER: UEFI firmware rejected the signed update payload structure. Update OEM BIOS/UEFI firmware first.' }
        '0x80070490' { return 'ELEMENT NOT FOUND: Required KEK (Key Exchange Key) or baseline Secure Boot variable is missing from firmware.' }
        '0x800705B4' { return 'TIMEOUT: UEFI firmware servicing call timed out before completing.' }
        '0xC0000022' { return 'STATUS_ACCESS_DENIED: Kernel/UEFI driver refused SetFirmwareEnvironmentVariable. Check BIOS Secure Boot lock or Tamper Protection.' }
        '0xC00000BB' { return 'STATUS_NOT_SUPPORTED: System UEFI firmware does not support runtime Secure Boot variable updates via OS.' }
        '0xC000000D' { return 'STATUS_INVALID_PARAMETER: Firmware rejected the signature format. Install latest OEM BIOS/UEFI firmware first.' }
        '0x800F081F' { return 'CBS_E_SOURCE_MISSING: Windows servicing payload files for 2023 CA are missing from WinSxS. Install latest Cumulative Update.' }
        default      { return 'UNMAPPED ERROR: Check Event Viewer -> Windows Logs -> System (Source: Microsoft-Windows-TPM-WMI, Event IDs 1032, 1795, 1796, 1801, 1802, 1803) for details.' }
    }
}

function Get-WindowsOsInfoCompat {
    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $productName = [string](Get-RegValueSafe -Path $cv -Name 'ProductName')
    $displayVer  = [string](Get-RegValueSafe -Path $cv -Name 'DisplayVersion')
    $releaseId   = [string](Get-RegValueSafe -Path $cv -Name 'ReleaseId')
    $buildStr    = [string](Get-RegValueSafe -Path $cv -Name 'CurrentBuildNumber')
    $ubr         = Get-RegValueSafe -Path $cv -Name 'UBR'

    $buildNum = 0
    [void][int]::TryParse($buildStr, [ref]$buildNum)
    if ($buildNum -le 0) {
        try { $buildNum = [int][System.Environment]::OSVersion.Version.Build } catch { $buildNum = 0 }
    }
    $verLabel = if (-not [string]::IsNullOrEmpty($displayVer)) {
        $displayVer
    } elseif (-not [string]::IsNullOrEmpty($releaseId)) {
        $releaseId
    } elseif ($buildNum -eq 10240) {
        '1507'
    } else {
        "Build $buildNum"
    }
    $osFamily = if ($buildNum -ge 22000) { 'Windows 11' } elseif ($buildNum -ge 10240) { 'Windows 10' } else { 'Windows (Legacy)' }
    if ($buildNum -ge 22000 -and $productName -match '^Windows 10\b') {
        $productName = $productName -replace '^Windows 10\b', 'Windows 11'
    }
    if ([string]::IsNullOrEmpty($productName)) { $productName = $osFamily }

    return New-Object PSObject -Property @{
        ProductName = $productName
        Version     = $verLabel
        BuildNumber = $buildNum
        FullBuild   = if ($null -ne $ubr) { "$buildNum.$ubr" } else { "$buildNum" }
        Arch        = if ($env:PROCESSOR_ARCHITECTURE) { $env:PROCESSOR_ARCHITECTURE } else { 'Unknown' }
    }
}

function Get-SecureBootStateSafe {
    # Layer 1: Official SecureBoot PowerShell cmdlet
    try {
        $enabled = Confirm-SecureBootUEFI
        return New-Object PSObject -Property @{ Supported = $true; Enabled = [bool]$enabled; Source = 'Confirm-SecureBootUEFI' }
    } catch { }

    # Layer 2: Kernel SecureBoot\State & PEFirmwareType registry fallback
    $sbRegVal = Get-RegValueSafe -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -Name 'UEFISecureBootEnabled'
    if ($null -ne $sbRegVal) {
        return New-Object PSObject -Property @{ Supported = $true; Enabled = ([int]$sbRegVal -eq 1); Source = 'RegistryFallback' }
    }
    $peFw = Get-RegValueSafe -Path 'HKLM:\SYSTEM\CurrentControlSet\Control' -Name 'PEFirmwareType'
    if ($null -ne $peFw -and [int]$peFw -eq 2) {
        return New-Object PSObject -Property @{ Supported = $true; Enabled = $false; Source = 'PEFirmwareTypeFallback' }
    }
    return New-Object PSObject -Property @{ Supported = $false; Enabled = $false; Source = 'UnsupportedOrLegacyBIOS' }
}

function Get-SecureBootTaskSafe {
    # Layer 1: ScheduledTasks PowerShell module
    try {
        $t = Get-ScheduledTask -TaskPath '\Microsoft\Windows\PI\' -TaskName 'Secure-Boot-Update' -ErrorAction Stop
        if ($null -ne $t) {
            $st = [string]$t.State
            return New-Object PSObject -Property @{ Exists = $true; Disabled = ($st -eq 'Disabled'); State = $st; Source = 'ScheduledTasks' }
        }
    } catch { }

    # Layer 2: Native schtasks.exe CLI fallback (older/minimal Windows 10 builds)
    try {
        $schExe = Join-Path ([Environment]::SystemDirectory) 'schtasks.exe'
        if (Test-Path -LiteralPath $schExe) {
            $out = (& $schExe /query /tn '\Microsoft\Windows\PI\Secure-Boot-Update' /fo LIST 2>&1 | Out-String)
            if ($LASTEXITCODE -eq 0) {
                $isDis = ($out -match '(?im)^\s*(Status|Scheduled Task State)\s*:\s*Disabled\b')
                $st = if ($isDis) { 'Disabled (schtasks)' } else { 'Present (schtasks)' }
                return New-Object PSObject -Property @{ Exists = $true; Disabled = $isDis; State = $st; Source = 'schtasks' }
            }
        }
    } catch { }

    return New-Object PSObject -Property @{ Exists = $false; Disabled = $false; State = 'NotFound'; Source = 'None' }
}

function New-BitLockerResult {
    param(
        [bool]$Active,
        [string]$State,
        [string]$Detail,
        $HasRecoveryPassword,
        [string]$Source
    )
    return New-Object PSObject -Property @{
        Active              = $Active
        State               = $State
        Detail              = $Detail
        HasRecoveryPassword = $HasRecoveryPassword
        Source              = $Source
    }
}

function Get-BitLockerStatusFromModule {
    param([string]$Drive)
    try {
        Import-Module BitLocker -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction Stop
        $vol = Get-BitLockerVolume -MountPoint $Drive -ErrorAction Stop
        if ($null -eq $vol) { return $null }

        $protStr = [string]$vol.ProtectionStatus
        $active  = ($protStr -eq 'On' -or $protStr -eq '1')
        $state   = if ($active) { 'On' } else { 'OffOrSuspended' }
        $detail  = ([string]$vol.VolumeStatus) + ' / Protection: ' + $protStr
        $hasRec  = $null
        if ($vol.PSObject.Properties.Name -contains 'KeyProtector') {
            $kps = @($vol.KeyProtector)
            $hasRec = (@($kps | Where-Object { $null -ne $_ -and ($_.PSObject.Properties.Name -contains 'KeyProtectorType') -and ([string]$_.KeyProtectorType) -eq 'RecoveryPassword' }).Count -gt 0)
        }
        return (New-BitLockerResult -Active $active -State $state -Detail $detail -HasRecoveryPassword $hasRec -Source 'BitLockerModule')
    } catch {
        return $null
    }
}

function Get-BitLockerStatusFromCim {
    param([string]$Drive)
    try {
        $filter = "DriveLetter='" + $Drive.Replace("'", "''") + "'"
        $encVol = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -Filter $filter -ErrorAction Stop) | Select-Object -First 1
        if ($null -eq $encVol) { return $null }

        $psCode = 2
        try {
            $psRes = Invoke-CimMethod -InputObject $encVol -MethodName 'GetProtectionStatus' -ErrorAction Stop
            if ($null -ne $psRes -and ($psRes.PSObject.Properties.Name -contains 'ReturnValue') -and $psRes.ReturnValue -eq 0 -and ($psRes.PSObject.Properties.Name -contains 'ProtectionStatus')) {
                $psCode = [int]$psRes.ProtectionStatus
            }
        } catch {
            if ($encVol.PSObject.Properties.Name -contains 'ProtectionStatus') {
                $psCode = [int]$encVol.ProtectionStatus
            }
        }

        $csCode = -1
        try {
            $csRes = Invoke-CimMethod -InputObject $encVol -MethodName 'GetConversionStatus' -ErrorAction Stop
            if ($null -ne $csRes -and ($csRes.PSObject.Properties.Name -contains 'ReturnValue') -and $csRes.ReturnValue -eq 0 -and ($csRes.PSObject.Properties.Name -contains 'ConversionStatus')) {
                $csCode = [int]$csRes.ConversionStatus
            }
        } catch { }

        $csText = switch ($csCode) {
            0 { 'FullyDecrypted' }
            1 { 'FullyEncrypted' }
            2 { 'EncryptionInProgress' }
            3 { 'DecryptionInProgress' }
            4 { 'EncryptionPaused' }
            5 { 'DecryptionPaused' }
            default { 'VolumeStateUnknown' }
        }

        $hasRec = $null
        try {
            $kpRes = Invoke-CimMethod -InputObject $encVol -MethodName 'GetKeyProtectors' -Arguments @{ KeyProtectorType = [uint32]3 } -ErrorAction Stop
            if ($null -ne $kpRes -and ($kpRes.PSObject.Properties.Name -contains 'ReturnValue') -and $kpRes.ReturnValue -eq 0 -and ($kpRes.PSObject.Properties.Name -contains 'VolumeKeyProtectorID')) {
                $ids = @($kpRes.VolumeKeyProtectorID | Where-Object { -not [string]::IsNullOrEmpty($_) })
                $hasRec = ($ids.Count -gt 0)
            }
        } catch { }

        if ($psCode -eq 1) {
            return (New-BitLockerResult -Active $true -State 'On' -Detail "$csText / Protection: On (Win32_EncryptableVolume)" -HasRecoveryPassword $hasRec -Source 'Win32_EncryptableVolume')
        }
        if ($psCode -eq 0) {
            return (New-BitLockerResult -Active $false -State 'OffOrSuspended' -Detail "$csText / Protection: Off or Suspended (Win32_EncryptableVolume)" -HasRecoveryPassword $hasRec -Source 'Win32_EncryptableVolume')
        }
        return (New-BitLockerResult -Active $false -State 'Unknown' -Detail "$csText / Protection: Unknown (Win32_EncryptableVolume)" -HasRecoveryPassword $hasRec -Source 'Win32_EncryptableVolume')
    } catch {
        return $null
    }
}

function Get-BitLockerStatusFromManageBde {
    param([string]$Drive)
    try {
        $bdeExe = Join-Path ([Environment]::SystemDirectory) 'manage-bde.exe'
        if (-not (Test-Path -LiteralPath $bdeExe)) { return $null }
        $bde = (& $bdeExe -status $Drive 2>&1 | Out-String)
        if ($bde -match 'Protection On') {
            return (New-BitLockerResult -Active $true -State 'On' -Detail 'Protection On (manage-bde)' -HasRecoveryPassword $null -Source 'manage-bde')
        }
        if ($bde -match 'Protection Off') {
            return (New-BitLockerResult -Active $false -State 'OffOrSuspended' -Detail 'Protection Off/Suspended (manage-bde)' -HasRecoveryPassword $null -Source 'manage-bde')
        }
        return (New-BitLockerResult -Active $false -State 'Unknown' -Detail 'Unrecognized manage-bde output (localized or restricted)' -HasRecoveryPassword $null -Source 'manage-bde')
    } catch {
        return $null
    }
}

function Get-BitLockerStatusCompat {
    param([string]$Drive)
    $res = Get-BitLockerStatusFromModule -Drive $Drive
    if ($null -ne $res) { return $res }

    $res = Get-BitLockerStatusFromCim -Drive $Drive
    if ($null -ne $res) { return $res }

    $res = Get-BitLockerStatusFromManageBde -Drive $Drive
    if ($null -ne $res) { return $res }

    return (New-BitLockerResult -Active $false -State 'Unknown' -Detail 'Unable to query encryption state' -HasRecoveryPassword $null -Source 'None')
}

function Suspend-BitLockerCompat {
    param(
        [string]$Drive,
        [uint32]$RebootCount = 2
    )
    # Layer 1: Official BitLocker PowerShell cmdlet (-RebootCount 0..15)
    try {
        Import-Module BitLocker -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction Stop
        Suspend-BitLocker -MountPoint $Drive -RebootCount ([int]$RebootCount) -ErrorAction Stop | Out-Null
        return $true
    } catch { }

    # Layer 2: Official CIM Win32_EncryptableVolume.DisableKeyProtectors(DisableCount = 0..15)
    try {
        $filter = "DriveLetter='" + $Drive.Replace("'", "''") + "'"
        $encVol = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -Filter $filter -ErrorAction Stop) | Select-Object -First 1
        if ($null -ne $encVol) {
            $res = Invoke-CimMethod -InputObject $encVol -MethodName 'DisableKeyProtectors' -Arguments @{ DisableCount = [uint32]$RebootCount } -ErrorAction Stop
            if ($null -ne $res -and $res.ReturnValue -eq 0) { return $true }
        }
    } catch { }

    # Layer 3: Native manage-bde CLI (-rc 0..15)
    try {
        $bdeExe = Join-Path ([Environment]::SystemDirectory) 'manage-bde.exe'
        if (Test-Path -LiteralPath $bdeExe) {
            & $bdeExe -protectors -disable $Drive -rc ([int]$RebootCount) > $null 2>&1
            if ($LASTEXITCODE -eq 0) { return $true }
        }
    } catch { }

    return $false
}

function Get-PowerSourceStatus {
    try {
        $bats = @(Get-CimInstance -ClassName 'Win32_Battery' -ErrorAction Stop)
        if ($bats.Count -eq 0) {
            return New-Object PSObject -Property @{ State = 'DesktopOrNoBattery'; Detail = 'No internal battery detected (Desktop / AC system)' }
        }
        $states = @($bats | ForEach-Object {
            if ($null -ne $_ -and ($_.PSObject.Properties.Name -contains 'BatteryStatus')) { $_.BatteryStatus }
        } | Where-Object { $null -ne $_ })
        if ($states.Count -eq 0) {
            return New-Object PSObject -Property @{ State = 'Unknown'; Detail = 'Battery present (status unavailable)' }
        }
        $hasAc    = (@($states | Where-Object { $_ -in @(2, 6, 7, 8, 9) }).Count -gt 0)
        $hasDisch = (@($states | Where-Object { $_ -in @(1, 4, 5) }).Count -gt 0)
        if ($hasDisch -and -not $hasAc) {
            return New-Object PSObject -Property @{ State = 'OnBattery'; Detail = 'BATTERY POWER DETECTED (discharging - not on AC)' }
        }
        if ($hasAc) {
            return New-Object PSObject -Property @{ State = 'OnAcPower'; Detail = 'AC power detected (battery connected to AC / charging)' }
        }
        return New-Object PSObject -Property @{ State = 'Unknown'; Detail = 'Battery present (power state indeterminate)' }
    } catch {
        return New-Object PSObject -Property @{ State = 'Unknown'; Detail = 'Unable to query Win32_Battery power state' }
    }
}

function Test-UefiAndComplianceGateCompat {
    Set-TerminalProgress -State 1 -Percent 15
    Write-Host '[CHECK 1/7] Verifying UEFI Secure Boot state, SetupMode, and current certificates...'
    Import-Module SecureBoot -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction SilentlyContinue

    $sbInfo = Get-SecureBootStateSafe
    if (-not $sbInfo.Supported) {
        Write-Host '[BLOCKED] Secure Boot is unsupported or system is booted in Legacy/CSM mode.' -ForegroundColor Red
        Write-Host '          Switch firmware from Legacy/CSM to UEFI Native mode before proceeding.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 3
        return $null
    }
    if (-not $sbInfo.Enabled) {
        Write-Host '[BLOCKED] Secure Boot is currently DISABLED in UEFI firmware.' -ForegroundColor Red
        Write-Host '          Enable Secure Boot in UEFI/BIOS settings before proceeding.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 4
        return $null
    }

    try {
        $setupModeVar = Get-SecureBootUEFI -Name SetupMode -ErrorAction Stop
        if ($null -ne $setupModeVar -and $null -ne $setupModeVar.Bytes -and $setupModeVar.Bytes.Length -gt 0 -and $setupModeVar.Bytes[0] -ne 0) {
            Write-Host '[BLOCKED] UEFI Secure Boot is in SetupMode (SetupMode = 1).' -ForegroundColor Red
            Write-Host '          Restore factory default Secure Boot keys in UEFI/BIOS settings so' -ForegroundColor Gray
            Write-Host '          SetupMode returns to 0 (User Mode) before enrolling Microsoft keys.' -ForegroundColor Gray
            Set-TerminalProgress -State 2 -Percent 100
            $script:ExitCode = 8
            return $null
        }
    } catch {
        Write-Host '[WARN] Could not query UEFI SetupMode variable; continuing...' -ForegroundColor Yellow
    }

    $has2023       = $false
    $has3p2011     = $false
    $has3p2023     = $false
    $hasOptRom2023 = $false
    $kek2023       = $false

    try {
        $dbVar = Get-SecureBootUEFI -Name db -ErrorAction Stop
        if ($null -ne $dbVar -and $null -ne $dbVar.Bytes -and $dbVar.Bytes.Length -gt 0) {
            $dbText        = [System.Text.Encoding]::ASCII.GetString($dbVar.Bytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbVar.Bytes)
            $has2023       = ($dbText -match 'Windows UEFI CA 2023')
            $has3p2011     = ($dbText -match 'Microsoft Corporation UEFI CA 2011')
            $has3p2023     = ($dbText -match 'Microsoft UEFI CA 2023')
            $hasOptRom2023 = ($dbText -match 'Microsoft Option ROM UEFI CA 2023')
        }
    } catch {
        Write-Host ('[WARN] Could not parse UEFI db variable: ' + $_.Exception.Message) -ForegroundColor Yellow
    }

    try {
        $kekVar = Get-SecureBootUEFI -Name KEK -ErrorAction Stop
        if ($null -ne $kekVar -and $null -ne $kekVar.Bytes -and $kekVar.Bytes.Length -gt 0) {
            $kekText = [System.Text.Encoding]::ASCII.GetString($kekVar.Bytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($kekVar.Bytes)
            $kek2023 = ($kekText -match 'Microsoft Corporation KEK 2K CA 2023')
        }
    } catch { }

    $sbPath      = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'
    $servPath    = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'
    $capable     = Get-RegValueSafe -Path $servPath -Name 'WindowsUEFICA2023Capable'
    $status      = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023Status'
    $availCurU32 = ConvertTo-UInt32Safe -Value (Get-RegValueSafe -Path $sbPath -Name 'AvailableUpdates')
    $availPolU32 = ConvertTo-UInt32Safe -Value (Get-RegValueSafe -Path $servPath -Name 'AvailableUpdatesPolicy')
    $optOut      = Get-RegValueSafe -Path $sbPath -Name 'HighConfidenceOptOut'

    $needs3p2023    = $has3p2011 -and (-not $has3p2023 -or -not $hasOptRom2023)
    $bootMgrReady   = if ($null -ne $capable) { [int]$capable -ge 2 } else { ($status -eq 'Updated') }
    $fullyCompliant = $has2023 -and $kek2023 -and $bootMgrReady -and (-not $needs3p2023)

    if ($fullyCompliant) {
        Write-Host '[SKIP] Device ALREADY has Windows UEFI CA 2023, KEK 2K CA 2023, and the 2023 Boot Manager active.' -ForegroundColor Cyan
        Write-Host '       No changes needed (BitLocker was not modified). Exiting cleanly.' -ForegroundColor Gray
        Set-TerminalProgress -State 1 -Percent 100
        $script:ExitCode = 0
        return $null
    }

    Write-Host ('[PASS] Secure Boot ENABLED (User Mode). DB 2023: ' + $has2023 + ' | KEK 2023: ' + $kek2023 + ' | BootMgr Capable: ' + $(if ($null -ne $capable) { $capable } else { 'N/A' })) -ForegroundColor Green
    if ($null -ne $availCurU32 -and (($availCurU32 -band 0x1944) -ne 0)) {
        Write-Host ('[INFO] Pending additive flags already staged in AvailableUpdates: ' + ('0x{0:X4}' -f $availCurU32) + ' [' + (Format-AvailableUpdatesFlags -Mask $availCurU32) + ']') -ForegroundColor Cyan
    }
    if ($null -ne $availPolU32) {
        Write-Host ('[NOTE] Enterprise policy AvailableUpdatesPolicy is set (' + ('0x{0:X4}' -f $availPolU32) + '); GPO/MDM policy may govern AvailableUpdates on refresh.') -ForegroundColor Yellow
    }
    if ($optOut -eq 1) {
        Write-Host '[NOTE] HighConfidenceOptOut = 1 is set (automatic Windows Update rollout opted out; manual staging still works).' -ForegroundColor Yellow
    }
    return New-Object PSObject -Property @{ Has2023 = $has2023 }
}

function Test-TaskAndPayloadGateCompat {
    Set-TerminalProgress -State 1 -Percent 28
    Write-Host '[CHECK 2/7] Verifying Secure-Boot-Update scheduled task and 2023 CA payloads...'

    $sbTaskInfo = Get-SecureBootTaskSafe
    if (-not $sbTaskInfo.Exists) {
        Write-Host '[BLOCKED] Scheduled task \Microsoft\Windows\PI\Secure-Boot-Update is missing.' -ForegroundColor Red
        Write-Host '          Install current Windows Cumulative Updates (or Windows 10 ESU/LTSC updates), reboot, and retry.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 9
        return $false
    }
    if ($sbTaskInfo.Disabled) {
        Write-Host '[BLOCKED] Scheduled task \Microsoft\Windows\PI\Secure-Boot-Update is DISABLED.' -ForegroundColor Red
        Write-Host '          Enable the scheduled task first, then re-run this script.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 12
        return $false
    }

    $sbDir   = Join-Path $env:WINDIR 'System32\SecureBootUpdates'
    $allBins = @(Get-ChildItem -LiteralPath $sbDir -Filter '*.bin' -ErrorAction SilentlyContinue)
    $caBins  = @($allBins | Where-Object { $_.Name -notmatch '^dbxupdate' })
    if ($allBins.Count -eq 0 -or $caBins.Count -eq 0) {
        Write-Host ('[BLOCKED] Required 2023 CA update payloads are missing from ' + $sbDir + '.') -ForegroundColor Red
        if ($allBins.Count -gt 0) {
            Write-Host ('          Found only: ' + (($allBins | ForEach-Object { $_.Name }) -join ', ')) -ForegroundColor Yellow
        }
        Write-Host '          Install current Windows Cumulative Updates (or Windows 10 ESU/LTSC updates), reboot, and retry.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 9
        return $false
    }

    Write-Host ('[PASS] Task ready (' + $sbTaskInfo.State + '); ' + $allBins.Count + ' payload file(s) found (' + (($caBins | Select-Object -First 4 | ForEach-Object { $_.Name }) -join ', ') + ').') -ForegroundColor Green
    return $true
}

function Test-PendingRebootAndFirmwareGate {
    Set-TerminalProgress -State 1 -Percent 40
    Write-Host '[CHECK 3/7] Checking pending Windows reboots and firmware capsule state...'

    $pendingReboot = (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or
                     (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
    if ($pendingReboot) {
        Write-Host '[BLOCKED] A Windows reboot is already pending from prior updates/drivers.' -ForegroundColor Red
        Write-Host '          Reboot the device first so UEFI capsule/NVRAM queues are clear.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 5
        return $false
    }

    $fwUpdatePending = $false
    try {
        $fwDevs = @(Get-CimInstance -ClassName 'Win32_PnPEntity' -Filter "PNPClass='Firmware'" -ErrorAction SilentlyContinue)
        foreach ($d in $fwDevs) {
            if ($null -ne $d -and ($d.PSObject.Properties.Name -contains 'ConfigManagerErrorCode') -and $d.ConfigManagerErrorCode -eq 14) {
                $fwUpdatePending = $true
            }
        }
    } catch { }
    if ($fwUpdatePending) {
        Write-Host '[BLOCKED] A UEFI/BIOS firmware device reports a pending restart (ConfigManagerErrorCode = 14).' -ForegroundColor Red
        Write-Host '          Complete the OEM firmware update and reboot FIRST, then re-run this script.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 5
        return $false
    }

    Write-Host '[PASS] No OS or UEFI firmware restart pending.' -ForegroundColor Green
    Write-Host ''
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
    Write-Host ' SAFETY RULE: NEVER apply Secure Boot DB/KEK updates on the same reboot as' -ForegroundColor Yellow
    Write-Host '              an OEM BIOS/UEFI firmware flash (flash BIOS first, reboot,' -ForegroundColor Yellow
    Write-Host '              then apply Secure Boot updates on a separate reboot).' -ForegroundColor Yellow
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
    if (-not (Read-YesNoPrompt -Prompt 'Confirm NO OEM BIOS/UEFI firmware update is queued for the next reboot?')) {
        Write-Host '[ABORTED] Finish the OEM BIOS/UEFI firmware update and reboot first.' -ForegroundColor Yellow
        $script:ExitCode = 5
        return $false
    }
    return $true
}

function Select-DeploymentMode {
    param([bool]$Has2023)
    Set-TerminalProgress -State 1 -Percent 52
    Write-Host ''
    Write-Host '[CHECK 4/7] Select Secure Boot 2023 Deployment Mode'
    Write-Host '----------------------------------------------------------------------------'
    Write-Host '  [1] Full 2023 CA, KEK & Boot Manager (0x5944 - Microsoft Recommended)' -ForegroundColor Green
    Write-Host '      Adds Windows UEFI CA 2023 (0x0040), KEK 2K CA 2023 (0x0004),' -ForegroundColor Gray
    Write-Host '      conditional 3rd-party/Option ROM 2023 CAs (0x4000|0x1000|0x0800),' -ForegroundColor Gray
    Write-Host '      and 2023-signed Boot Manager (0x0100).' -ForegroundColor Gray
    Write-Host '  [2] Windows UEFI CA 2023 DB Only (0x0040 - Minimal / Legacy Win10)' -ForegroundColor Cyan
    Write-Host '      Adds Windows UEFI CA 2023 to UEFI db only.' -ForegroundColor Gray
    Write-Host '  [Q] Cancel and exit without modifying BitLocker or the registry' -ForegroundColor Yellow
    Write-Host '  NOTE: This toolkit NEVER sets irreversible DBX revocation flags' -ForegroundColor White
    Write-Host '        (0x0002, 0x0080, 0x0200, 0x0400).' -ForegroundColor White
    Write-Host '----------------------------------------------------------------------------'

    while ($true) {
        $choice = Read-Host -Prompt 'Select deployment mode [1 / 2 / Q]'
        if ($null -eq $choice) { $choice = 'Q' }
        $c = $choice.Trim().ToUpperInvariant()
        if ($c -eq '1') {
            $mode = New-Object PSObject -Property @{ Mask = [uint32]0x5944; Label = 'Full 2023 CA + KEK + Boot Manager (0x5944)' }
            Write-Host ('[SELECTED] ' + $mode.Label) -ForegroundColor Cyan
            return $mode
        }
        if ($c -eq '2') {
            if ($Has2023) {
                Write-Host '[SKIP] Windows UEFI CA 2023 is ALREADY enrolled in UEFI db. No 0x0040 update needed.' -ForegroundColor Cyan
                Write-Host '       Tip: Re-run and choose Mode 1 (0x5944) if KEK 2023 or 2023 Boot Manager is still needed.' -ForegroundColor Gray
                Set-TerminalProgress -State 1 -Percent 100
                $script:ExitCode = 0
                return $null
            }
            $mode = New-Object PSObject -Property @{ Mask = [uint32]0x0040; Label = 'Windows UEFI CA 2023 DB Only (0x0040)' }
            Write-Host ('[SELECTED] ' + $mode.Label) -ForegroundColor Cyan
            return $mode
        }
        if ($c -eq 'Q') {
            Write-Host '[ABORTED] Cancelled by operator before BitLocker or registry changes.' -ForegroundColor Yellow
            $script:ExitCode = 6
            return $null
        }
        Write-Host '  Please enter 1, 2, or Q.' -ForegroundColor Yellow
    }
}

function Invoke-BitLockerSafetyGateCompat {
    Set-TerminalProgress -State 1 -Percent 74
    Write-Host ''
    Write-Host ('[CHECK 6/7] Checking BitLocker / Device Encryption on ' + $env:SystemDrive + '...')
    $bl = Get-BitLockerStatusCompat -Drive $env:SystemDrive

    if (-not $bl.Active -and $bl.State -ne 'Unknown') {
        Write-Host ('[PASS] BitLocker / Device Encryption is OFF or SUSPENDED (' + $bl.Detail + ').') -ForegroundColor Green
        return New-Object PSObject -Property @{ Passed = $true; SuspendMode = 'NotNeeded' }
    }

    if ($bl.State -eq 'Unknown') {
        Write-Host ('[WARNING] Could not verify BitLocker / Device Encryption state (' + $bl.Detail + ').') -ForegroundColor Yellow
        if (-not (Read-YesNoPrompt -Prompt 'Confirm BitLocker/Device Encryption is OFF or SUSPENDED and your Recovery Key is backed up?')) {
            Write-Host '[ABORTED] Verify BitLocker status manually before proceeding.' -ForegroundColor Yellow
            $script:ExitCode = 2
            return New-Object PSObject -Property @{ Passed = $false; SuspendMode = 'None' }
        }
        Write-Host '[CONFIRMED] Operator confirmed BitLocker / Recovery Key safety.' -ForegroundColor Cyan
        return New-Object PSObject -Property @{ Passed = $true; SuspendMode = 'UnknownConfirmed' }
    }

    Write-Host ''
    Write-Host ('[WARNING] BitLocker / Device Encryption is ACTIVE on ' + $env:SystemDrive + ' (' + $bl.Detail + ').') -ForegroundColor Yellow
    if ($bl.HasRecoveryPassword -eq $false) {
        Write-Host '[!] NO 48-digit Recovery Password protector was detected on this volume!' -ForegroundColor Red
    } elseif ($bl.HasRecoveryPassword -eq $true) {
        Write-Host '    Recovery Password protector is present on this volume.' -ForegroundColor Cyan
    }
    Write-Host '    Modifying Secure Boot DB/KEK or Boot Manager alters TPM PCR[7] and will' -ForegroundColor White
    Write-Host '    trigger a BitLocker Recovery Key prompt on reboot unless suspended first.' -ForegroundColor White
    Write-Host ''
    if (-not (Read-YesNoPrompt -Prompt 'Confirm you have verified a backup of the BitLocker Recovery Key (Entra ID / AD / Microsoft Account / offline copy)?')) {
        Write-Host '[ABORTED] Back up the BitLocker Recovery Key before applying Secure Boot updates.' -ForegroundColor Yellow
        $script:ExitCode = 2
        return New-Object PSObject -Property @{ Passed = $false; SuspendMode = 'None' }
    }

    Write-Host ''
    Write-Host '  Select BitLocker Suspension Mode:' -ForegroundColor Cyan
    Write-Host '  [1] Suspend for 2 reboot cycles (-rc 2 / DisableCount=2 - Recommended; auto-resumes)' -ForegroundColor Green
    Write-Host '  [2] Suspend indefinitely until manually re-enabled (-rc 0 / DisableCount=0)' -ForegroundColor White
    Write-Host '  [Q] Cancel and leave BitLocker active' -ForegroundColor Yellow

    [uint32]$rebootCount = 2
    $suspendMode = 'AutoResume2'
    while ($true) {
        $blChoice = Read-Host -Prompt 'Select suspension mode [1 / 2 / Q]'
        if ($null -eq $blChoice) { $blChoice = 'Q' }
        $bc = $blChoice.Trim().ToUpperInvariant()
        if ($bc -eq '1') { $rebootCount = [uint32]2; $suspendMode = 'AutoResume2'; break }
        if ($bc -eq '2') { $rebootCount = [uint32]0; $suspendMode = 'Indefinite'; break }
        if ($bc -eq 'Q') {
            Write-Host '[ABORTED] BitLocker was left active. Re-run when ready to suspend.' -ForegroundColor Yellow
            $script:ExitCode = 2
            return New-Object PSObject -Property @{ Passed = $false; SuspendMode = 'None' }
        }
        Write-Host '  Please enter 1, 2, or Q.' -ForegroundColor Yellow
    }

    $suspended = Suspend-BitLockerCompat -Drive $env:SystemDrive -RebootCount $rebootCount
    $blVerify  = Get-BitLockerStatusCompat -Drive $env:SystemDrive
    if (-not $suspended -or $blVerify.Active) {
        Write-Host ('[ERROR] Failed to suspend BitLocker / Device Encryption on ' + $env:SystemDrive + '.') -ForegroundColor Red
        Write-Host '        On Windows Home (Device Encryption), pause or turn off Device Encryption' -ForegroundColor Gray
        Write-Host '        in Settings -> Update & Security / Privacy & security -> Device encryption, then retry.' -ForegroundColor Gray
        $script:ExitCode = 2
        return New-Object PSObject -Property @{ Passed = $false; SuspendMode = 'None' }
    }

    $desc = if ($rebootCount -eq 2) { 'for 2 reboot cycles (auto-resumes after 2 reboots)' } else { 'indefinitely until manually re-enabled' }
    Write-Host ('[PASS] BitLocker protection suspended on ' + $env:SystemDrive + ' ' + $desc + '.') -ForegroundColor Green
    return New-Object PSObject -Property @{ Passed = $true; SuspendMode = $suspendMode }
}

function Invoke-PowerSourceGate {
    Set-TerminalProgress -State 1 -Percent 64
    $pwr = Get-PowerSourceStatus

    Write-Host ''
    Write-Host '[CHECK 5/7] Power Source Detection & AC Power / UPS Verification'
    Write-Host '----------------------------------------------------------------------------'
    if ($pwr.State -eq 'OnBattery') {
        Write-Host ('  [!] BATTERY WARNING: ' + $pwr.Detail) -ForegroundColor Red
        Write-Host '      Connect reliable AC wall power BEFORE writing UEFI Secure Boot NVRAM!' -ForegroundColor Yellow
    } else {
        Write-Host ('  Power Telemetry : ' + $pwr.Detail) -ForegroundColor $(if ($pwr.State -eq 'OnAcPower' -or $pwr.State -eq 'DesktopOrNoBattery') {'Green'} else {'Gray'})
    }
    Write-Host '  WARNING: UEFI NVRAM variable writes occur during the next reboot.' -ForegroundColor Yellow
    Write-Host '           Losing power mid-write can corrupt UEFI boot variables.' -ForegroundColor Yellow
    Write-Host '----------------------------------------------------------------------------'

    if (-not (Read-YesNoPrompt -Prompt 'Confirm this device is physically connected to reliable AC power / UPS?')) {
        Write-Host '[ABORTED] Connect reliable AC power and re-run this script.' -ForegroundColor Yellow
        $script:ExitCode = 6
        return $false
    }
    Write-Host '[CONFIRMED] Operator confirmed AC power is connected.' -ForegroundColor Green
    Write-Host ''
    return $true
}

function Invoke-AvailableUpdatesStagingCompat {
    param(
        [uint32]$TargetMask,
        [string]$SuspendMode
    )
    $sbPath   = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'
    $servPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'

    Set-TerminalProgress -State 1 -Percent 82
    Write-Host ('[CHECK 7/7] Merging ' + ('0x{0:X4}' -f $TargetMask) + ' into AvailableUpdates and triggering servicing task...')

    try {
        if (-not (Test-Path -LiteralPath $sbPath)) { New-Item -Path $sbPath -Force | Out-Null }
        $curU32 = ConvertTo-UInt32Safe -Value (Get-RegValueSafe -Path $sbPath -Name 'AvailableUpdates')
        [uint32]$newVal = if ($null -ne $curU32) { [uint32]($curU32 -bor $TargetMask) } else { $TargetMask }
        $dwordVal = [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$newVal), 0)
        New-ItemProperty -Path $sbPath -Name 'AvailableUpdates' -Value $dwordVal -PropertyType DWord -Force | Out-Null
        Write-Host ('[STEP 1/3] AvailableUpdates set to ' + ('0x{0:X4}' -f $newVal) + ' [' + (Format-AvailableUpdatesFlags -Mask $newVal) + ']') -ForegroundColor Green
    } catch {
        Write-Host ('[ERROR] Failed to write AvailableUpdates: ' + $_.Exception.Message) -ForegroundColor Red
        Write-Host '        Cause: Endpoint security Tamper Protection or registry ACLs blocked the write.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 7
        return
    }

    Write-Host '[STEP 2/3] Triggering \Microsoft\Windows\PI\Secure-Boot-Update scheduled task...'
    $taskTriggered = $false
    try {
        Start-ScheduledTask -TaskPath '\Microsoft\Windows\PI\' -TaskName 'Secure-Boot-Update' -ErrorAction Stop
        $taskTriggered = $true
    } catch {
        try {
            $schExe = Join-Path ([Environment]::SystemDirectory) 'schtasks.exe'
            if (Test-Path -LiteralPath $schExe) {
                & $schExe /run /tn '\Microsoft\Windows\PI\Secure-Boot-Update' > $null 2>&1
                if ($LASTEXITCODE -eq 0) { $taskTriggered = $true }
            }
        } catch { }
    }
    if ($taskTriggered) {
        Write-Host '[PASS] Scheduled task triggered successfully.' -ForegroundColor Green
    } else {
        Write-Host '[WARN] Scheduled task did not start immediately (it may already be running or queued for next boot).' -ForegroundColor Yellow
    }

    Write-Host '[STEP 3/3] Waiting 10 seconds to inspect immediate servicing status...'
    for ($s = 1; $s -le 10; $s++) {
        Set-TerminalProgress -State 1 -Percent (82 + $s)
        Start-Sleep -Seconds 1
    }

    Set-TerminalProgress -State 1 -Percent 98
    Write-Host ''
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ' DIAGNOSTIC STATUS & ERROR CODE REPORT' -ForegroundColor Cyan
    Write-Host '============================================================================' -ForegroundColor Cyan

    $availAfter = ConvertTo-UInt32Safe -Value (Get-RegValueSafe -Path $sbPath   -Name 'AvailableUpdates')
    $availPol   = ConvertTo-UInt32Safe -Value (Get-RegValueSafe -Path $servPath -Name 'AvailableUpdatesPolicy')
    $bucketConf = Get-RegValueSafe -Path $servPath -Name 'BucketConfidenceLevel'
    $optOut     = Get-RegValueSafe -Path $sbPath   -Name 'HighConfidenceOptOut'
    $muOptIn    = Get-RegValueSafe -Path $sbPath   -Name 'MicrosoftUpdateManagedOptIn'
    $uefiStatus = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023Status'
    $capAfter   = Get-RegValueSafe -Path $servPath -Name 'WindowsUEFICA2023Capable'
    $errCodeRaw = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023Error'
    $errEvId    = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023ErrorEvent'

    $evtInfo = $null
    $evtErr  = $null
    try { $evtInfo = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1801, 1808 } -MaxEvents 1 -ErrorAction Stop) | Select-Object -First 1 } catch { }
    try { $evtErr  = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1032, 1795, 1796, 1802, 1803 } -MaxEvents 1 -ErrorAction Stop) | Select-Object -First 1 } catch { }

    $availDisplay = if ($null -eq $availAfter -or $availAfter -eq 0) {
        '0x0000 (Cleared / Processed)'
    } elseif (($availAfter -band 0x1944) -ne 0) {
        ('0x{0:X4}' -f $availAfter) + ' (Pending Reboot: ' + (Format-AvailableUpdatesFlags -Mask $availAfter) + ')'
    } else {
        ('0x{0:X4}' -f $availAfter) + ' (Additive flags processed: ' + (Format-AvailableUpdatesFlags -Mask $availAfter) + ')'
    }

    Write-Host ('  AvailableUpdates Flag   : ' + $availDisplay)
    if ($null -ne $availPol) {
        Write-Host ('  AvailableUpdatesPolicy  : ' + ('0x{0:X4}' -f $availPol) + ' [' + (Format-AvailableUpdatesFlags -Mask $availPol) + ']') -ForegroundColor Cyan
    }
    Write-Host ('  UEFICA2023Status        : ' + $(if ($uefiStatus) { $uefiStatus } else { 'Not yet reported (Pending Reboot)' }))
    Write-Host ('  WindowsUEFICA2023Capable: ' + $(if ($null -ne $capAfter) { $capAfter } else { 'Not Reported' }))
    if ($optOut -eq 1) {
        Write-Host '  HighConfidenceOptOut    : 1 (Automatic Windows Update deployment opted out; manual trigger used)' -ForegroundColor Yellow
    }
    if ($null -ne $muOptIn) {
        Write-Host ('  MicrosoftUpdateManaged  : ' + $muOptIn) -ForegroundColor Gray
    }
    if (-not [string]::IsNullOrEmpty([string]$bucketConf)) {
        Write-Host ('  CFR Bucket Confidence   : ' + $bucketConf) -ForegroundColor Gray
    }
    if ($null -ne $evtInfo) {
        $evtDesc = if ($evtInfo.Id -eq 1808) { '2023 CA Update Completed' } else { '2023 CA Available / Pending Reboot' }
        Write-Host ('  Latest Status Event     : TPM-WMI Event ID ' + $evtInfo.Id + ' (' + $evtDesc + ' at ' + $evtInfo.TimeCreated + ')') -ForegroundColor Cyan
    }
    if ($null -ne $evtErr) {
        $superseded = ($null -ne $evtInfo -and $evtInfo.Id -eq 1808 -and $evtInfo.TimeCreated -ge $evtErr.TimeCreated)
        $evtSuffix  = if ($superseded) { ' - superseded by 1808' } else { '' }
        Write-Host ('  Latest Blocker Event    : TPM-WMI Event ID ' + $evtErr.Id + ' (at ' + $evtErr.TimeCreated + $evtSuffix + ')') -ForegroundColor $(if ($superseded) {'DarkGray'} else {'Yellow'})
    }

    $errU32 = ConvertTo-UInt32Safe -Value $errCodeRaw
    if ($null -ne $errU32 -and $errU32 -ne 0) {
        $hex      = '0x{0:X8}' -f $errU32
        $evSuffix = if ($null -ne $errEvId -and [int]$errEvId -ne 0) { " | Event ID: $errEvId" } else { '' }
        Write-Host ('  UEFICA2023Error Code    : ' + $hex + ' (Raw: ' + $errCodeRaw + $evSuffix + ')') -ForegroundColor Red
        Write-Host ('  Detailed Explanation    : ' + (Get-SecureBootErrorDescription -HexCode $hex)) -ForegroundColor Yellow
    } else {
        Write-Host '  UEFICA2023Error Code    : 0x00000000 (No errors reported)' -ForegroundColor Green
    }

    Write-Host ''
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Green
    Write-Host ' NEXT STEPS:' -ForegroundColor Green
    Write-Host ' 1. Perform a full Restart (not Fast Startup Shutdown) while on AC power.' -ForegroundColor White
    Write-Host ' 2. On many OEM models, TWO full restarts are required to commit KEK, DB,' -ForegroundColor White
    Write-Host '    and the 2023-signed Windows Boot Manager.' -ForegroundColor White
    Write-Host ' 3. Run Check-SecureBoot2023-Compat.cmd after rebooting to confirm readiness.' -ForegroundColor White
    if ($SuspendMode -eq 'AutoResume2') {
        Write-Host ' 4. BitLocker was suspended for 2 reboot cycles and will auto-resume after' -ForegroundColor White
        Write-Host ('    2 restarts (verify with: manage-bde -status ' + $env:SystemDrive + ').') -ForegroundColor Cyan
    } elseif ($SuspendMode -eq 'Indefinite') {
        Write-Host ' 4. Re-enable BitLocker manually once verified:' -ForegroundColor White
        Write-Host ('    manage-bde -protectors -enable ' + $env:SystemDrive) -ForegroundColor Cyan
    } else {
        Write-Host (' 4. Verify BitLocker status once complete (manage-bde -status ' + $env:SystemDrive + ').') -ForegroundColor White
    }
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Green
    Set-TerminalProgress -State 1 -Percent 100
    $script:ExitCode = 0
}

$sleepGuarded = $false
$quickEditGuarded = $false
[uint32]$origConsoleMode = 0

function Invoke-SecureBootEnrollmentCompat {
    $os            = Get-WindowsOsInfoCompat
    $hostNameLabel = if ($script:IsWindowsTerminal) { 'Windows Terminal' } else { 'Windows Console Host' }

    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ' Windows 10 & 11 (<= 24H2) Secure Boot 2023 Compatibility Enrollment v3.1.0' -ForegroundColor Cyan
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ('  OS / Build  : ' + $os.ProductName + ' ' + $os.Version + ' (Build ' + $os.FullBuild + ', ' + $os.Arch + ')') -ForegroundColor Gray
    Write-Host ('  Console Host: ' + $hostNameLabel + ' | Sleep Guard: ' + $(if ($sleepGuarded) {'Active'} else {'Unavailable'}) + ' | QuickEdit Anti-Pause: ' + $(if ($quickEditGuarded) {'Active'} else {'Unavailable'})) -ForegroundColor DarkGray
    Write-Host ''

    if ($os.BuildNumber -ge 26200) {
        Write-Host '[WRONG OS TRACK] This compatibility script targets Windows 11 24H2 and older (Builds 10240-26199).' -ForegroundColor Yellow
        Write-Host ('                 Detected: ' + $os.ProductName + ' ' + $os.Version + ' (Build ' + $os.FullBuild + ').') -ForegroundColor White
        Write-Host ''
        Write-Host '  ACTION: Run the Main Standalone script for Windows 11 25H2 and newer:' -ForegroundColor Cyan
        Write-Host '          scripts\Update-SecureBoot.cmd' -ForegroundColor White
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 11
        return
    }
    if ($os.BuildNumber -lt 10240) {
        Write-Host ('[UNSUPPORTED OS] Detected pre-Windows 10 build (' + $os.FullBuild + '). Windows 10 (1507+) or Windows 11 is required.') -ForegroundColor Red
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 11
        return
    }

    $uefiState = Test-UefiAndComplianceGateCompat
    if ($null -eq $uefiState) { return }
    if (-not (Test-TaskAndPayloadGateCompat)) { return }
    if (-not (Test-PendingRebootAndFirmwareGate)) { return }

    $mode = Select-DeploymentMode -Has2023 $uefiState.Has2023
    if ($null -eq $mode) { return }

    if (-not (Invoke-PowerSourceGate)) { return }

    $blGate = Invoke-BitLockerSafetyGateCompat
    if (-not $blGate.Passed) { return }

    Invoke-AvailableUpdatesStagingCompat -TargetMask $mode.Mask -SuspendMode $blGate.SuspendMode
}

try {
    try { $sleepGuarded = [SBUpdateCompatNative.ConsoleGuard]::PreventSleep() } catch { }
    try { $quickEditGuarded = [SBUpdateCompatNative.ConsoleGuard]::DisableQuickEdit([ref]$origConsoleMode) } catch { }
    Set-TerminalProgress -State 1 -Percent 5
    $null = Invoke-SecureBootEnrollmentCompat
} finally {
    Wait-ExitConfirmation
    Set-TerminalProgress -State 0 -Percent 0
    if ($quickEditGuarded) {
        try { [SBUpdateCompatNative.ConsoleGuard]::RestoreConsoleMode($origConsoleMode) } catch { }
    }
    if ($sleepGuarded) {
        try { [SBUpdateCompatNative.ConsoleGuard]::RestoreSleep() } catch { }
    }
}

exit $script:ExitCode
