@echo off
setlocal EnableExtensions
:: Version: 2.0.0
:: Windows 10 & Windows 11 UEFI Secure Boot 2023 Verification Audit (Read-Only)

:: ============================================================================
::  0. RESOLVE 64-BIT SYSTEM PATHS, UAC ELEVATION & OPTIONAL WINDOWS TERMINAL
:: ============================================================================
set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"
set "SCRIPT_PATH=%~f0"

net session >nul 2>&1
if errorlevel 1 (
    echo [WARNING] This script was NOT launched as Administrator.
    echo           Administrator privileges are required to inspect UEFI NVRAM,
    echo           BitLocker/Device Encryption, TPM, and system event logs.
    echo.
    choice /C YN /T 60 /D N /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N]: "
    if errorlevel 2 (
        echo.
        echo [ABORTED] Elevation declined or timed out. Right-click the script and select
        echo           "Run as administrator" when ready.
        pause
        exit /b 1
    )
    "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "Set-StrictMode -Version 2.0; try { $q = [char]34; $cmd = Join-Path $env:SYS_DIR 'cmd.exe'; $wd = Split-Path -Parent $env:SCRIPT_PATH; $arg = '/d /c ' + $q + $q + $env:SCRIPT_PATH + $q + $q; Start-Process -FilePath $cmd -ArgumentList $arg -WorkingDirectory $wd -Verb RunAs } catch { exit 1 }"
    if errorlevel 1 (
        echo [ERROR] UAC elevation prompt was cancelled or failed.
        pause
        exit /b 1
    )
    exit /b 0
)

if not defined WT_SESSION (
    where wt.exe >nul 2>&1
    if not errorlevel 1 (
        echo [INFO] Windows Terminal is installed on this device.
        choice /C YN /T 20 /D N /N /M "Switch to Windows Terminal for this audit? [Y/N] (20s, default No): "
        if not errorlevel 2 (
            "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "Set-StrictMode -Version 2.0; try { $q = [char]34; $cmd = Join-Path $env:SYS_DIR 'cmd.exe'; $wd = Split-Path -Parent $env:SCRIPT_PATH; $wdWt = if ($wd.EndsWith('\')) { $wd + '.' } else { $wd }; $wtPath = $env:SCRIPT_PATH.Replace(';', '\;'); $arg = '-d ' + $q + $wdWt + $q + ' ' + $q + $cmd + $q + ' /d /c ' + $q + $q + $wtPath + $q + $q; Start-Process -FilePath 'wt.exe' -ArgumentList $arg } catch { exit 1 }"
            if not errorlevel 1 exit /b 0
        )
        echo.
    )
)

:: Execute embedded Windows PowerShell 5.1 payload directly in memory (zero temp files)
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "$raw = [System.IO.File]::ReadAllText($env:SCRIPT_PATH); $m = '::___' + 'PS_BEGIN___'; $i = $raw.IndexOf($m); if ($i -lt 0) { exit 99 }; & ([scriptblock]::Create($raw.Substring($i + $m.Length)))"
set "AUDIT_EXIT=%ERRORLEVEL%"
echo.
pause
exit /b %AUDIT_EXIT%

::___PS_BEGIN___
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

# ============================================================================
#  SESSION-ONLY CONSOLE SAFETY (ZERO REGISTRY / POWER-PLAN MODIFICATIONS)
# ============================================================================
if (-not ('SBCheckNative.ConsoleGuard' -as [type])) {
    $consoleGuardCs = @'
using System;
using System.Runtime.InteropServices;
namespace SBCheckNative {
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
function Set-TerminalProgress {
    param(
        [int]$State,
        [int]$Percent = 0
    )
    if ($script:IsWindowsTerminal) {
        try {
            [Console]::Write(([char]27) + ']9;4;' + $State + ';' + $Percent + ([char]7))
        } catch { }
    }
}

function Get-RegValueSafe {
    param(
        [string]$Path,
        [string]$Name
    )
    try {
        $item = Get-ItemProperty -Path $Path -Name $Name -ErrorAction Stop
        if ($null -ne $item -and ($item.PSObject.Properties.Name -contains $Name)) {
            return $item.$Name
        }
    } catch { }
    return $null
}

function ConvertTo-UInt32Safe {
    param($Value)
    if ($null -eq $Value) { return $null }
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

function Get-WindowsOsInfo {
    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $productName = [string](Get-RegValueSafe -Path $cv -Name 'ProductName')
    $editionId   = [string](Get-RegValueSafe -Path $cv -Name 'EditionID')
    $displayVer  = [string](Get-RegValueSafe -Path $cv -Name 'DisplayVersion')
    $releaseId   = [string](Get-RegValueSafe -Path $cv -Name 'ReleaseId')
    $buildStr    = [string](Get-RegValueSafe -Path $cv -Name 'CurrentBuildNumber')
    $ubr         = Get-RegValueSafe -Path $cv -Name 'UBR'
    $buildNum    = 0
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
        'Unknown'
    }
    $osFamily = if ($buildNum -ge 22000) { 'Windows 11' } elseif ($buildNum -ge 10240) { 'Windows 10' } else { 'Windows (Legacy)' }
    if ($buildNum -ge 22000 -and $productName -match '^Windows 10\b') {
        $productName = $productName -replace '^Windows 10\b', 'Windows 11'
    }
    if ([string]::IsNullOrEmpty($productName)) { $productName = $osFamily }
    $arch      = if ($env:PROCESSOR_ARCHITECTURE) { $env:PROCESSOR_ARCHITECTURE } else { 'Unknown' }
    $fullBuild = if ($null -ne $ubr) { "$buildNum.$ubr" } else { "$buildNum" }
    return New-Object PSObject -Property @{
        OsFamily    = $osFamily
        ProductName = $productName
        EditionId   = $editionId
        Version     = $verLabel
        BuildNumber = $buildNum
        FullBuild   = $fullBuild
        Arch        = $arch
        IsWin11     = ($buildNum -ge 22000)
        IsWin10     = ($buildNum -ge 10240 -and $buildNum -lt 22000)
    }
}

function Get-SecureBootStateSafe {
    # Layer 1: Official SecureBoot PowerShell cmdlet
    try {
        $enabled = Confirm-SecureBootUEFI
        return New-Object PSObject -Property @{ Supported = $true; Enabled = [bool]$enabled; Source = 'Confirm-SecureBootUEFI' }
    } catch { }

    # Layer 2: Kernel SecureBoot\State & PEFirmwareType registry fallback (all Windows 10/11 builds)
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
        $schExe = Join-Path $env:SYS_DIR 'schtasks.exe'
        if (Test-Path $schExe) {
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

function Get-BitLockerStatusSafe {
    param([string]$Drive)
    $state = 'Unknown'
    $active = $false
    $detail = 'Unable to query encryption state'
    $hasRecovery = $null
    $source = 'None'

    # 1. Official BitLocker PowerShell module (Pro/Enterprise/Education/LTSC)
    try {
        Import-Module BitLocker -ErrorAction Stop
        $vol = Get-BitLockerVolume -MountPoint $Drive -ErrorAction Stop
        if ($null -ne $vol) {
            $source = 'BitLockerModule'
            $protStr = [string]$vol.ProtectionStatus
            $active = ($protStr -eq 'On' -or $protStr -eq '1')
            $state = if ($active) { 'On' } else { 'OffOrSuspended' }
            $detail = ([string]$vol.VolumeStatus) + ' / Protection: ' + $protStr
            $kps = @($vol.KeyProtector)
            $hasRecovery = (@($kps | Where-Object { $null -ne $_ -and ([string]$_.KeyProtectorType) -eq 'RecoveryPassword' }).Count -gt 0)
            return New-Object PSObject -Property @{
                Active              = $active
                State               = $state
                Detail              = $detail
                HasRecoveryPassword = $hasRecovery
                Source              = $source
            }
        }
    } catch { }

    # 2. Locale-independent CIM Win32_EncryptableVolume (supports Home Device Encryption & all locales)
    try {
        $filter = "DriveLetter='" + $Drive.Replace("'", "''") + "'"
        $encVol = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -Filter $filter -ErrorAction Stop) | Select-Object -First 1
        if ($null -ne $encVol) {
            $source = 'Win32_EncryptableVolume'
            $psCode = [int]$encVol.ProtectionStatus
            $csCode = [int]$encVol.ConversionStatus
            $csText = switch ($csCode) {
                0 { 'FullyDecrypted' }
                1 { 'FullyEncrypted' }
                2 { 'EncryptionInProgress' }
                3 { 'DecryptionInProgress' }
                4 { 'EncryptionPaused' }
                5 { 'DecryptionPaused' }
                default { "ConversionStatus=$csCode" }
            }
            if ($psCode -eq 1) {
                $active = $true
                $state = 'On'
                $detail = "$csText / Protection: On ($source)"
            } elseif ($psCode -eq 0) {
                $active = $false
                $state = 'OffOrSuspended'
                $detail = "$csText / Protection: Off or Suspended ($source)"
            } else {
                $active = $false
                $state = 'Unknown'
                $detail = "$csText / Protection: Unknown ($source)"
            }
            try {
                $kpRes = Invoke-CimMethod -InputObject $encVol -MethodName 'GetKeyProtectors' -Arguments @{ KeyProtectorType = [uint32]3 } -ErrorAction Stop
                if ($null -ne $kpRes -and ($kpRes.PSObject.Properties.Name -contains 'VolumeKeyProtectorID')) {
                    $ids = @($kpRes.VolumeKeyProtectorID | Where-Object { -not [string]::IsNullOrEmpty($_) })
                    $hasRecovery = ($ids.Count -gt 0)
                }
            } catch { }
            return New-Object PSObject -Property @{
                Active              = $active
                State               = $state
                Detail              = $detail
                HasRecoveryPassword = $hasRecovery
                Source              = $source
            }
        }
    } catch { }

    # 3. Fallback: manage-bde.exe (English output check; preserves Unknown on non-English locales)
    try {
        $bdeExe = Join-Path $env:SYS_DIR 'manage-bde.exe'
        if (Test-Path $bdeExe) {
            $bde = (& $bdeExe -status $Drive 2>&1 | Out-String)
            $source = 'manage-bde'
            if ($bde -match 'Protection On') {
                $active = $true
                $state = 'On'
                $detail = 'Protection On (manage-bde)'
            } elseif ($bde -match 'Protection Off') {
                $active = $false
                $state = 'OffOrSuspended'
                $detail = 'Protection Off/Suspended (manage-bde)'
            } else {
                $state = 'Unknown'
                $detail = 'Unrecognized manage-bde output (localized or restricted)'
            }
        }
    } catch { }

    return New-Object PSObject -Property @{
        Active              = $active
        State               = $state
        Detail              = $detail
        HasRecoveryPassword = $hasRecovery
        Source              = $source
    }
}

$sleepGuarded = $false
$quickEditGuarded = $false
[uint32]$origConsoleMode = 0
$script:ExitCode = 0

function Invoke-SecureBootAudit {
    $os = Get-WindowsOsInfo
    $hostNameLabel = if ($script:IsWindowsTerminal) { 'Windows Terminal' } else { 'Windows Console Host' }

    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ' Windows 10 & 11 UEFI Secure Boot 2023 Readiness Audit (Read-Only) v2.0.0' -ForegroundColor Cyan
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ('  OS / Build  : ' + $os.ProductName + ' ' + $os.Version + ' (Build ' + $os.FullBuild + ', ' + $os.Arch + ')') -ForegroundColor Gray
    Write-Host ('  Console Host: ' + $hostNameLabel + ' | Sleep Guard: ' + $(if ($sleepGuarded) {'Active'} else {'Unavailable'}) + ' | QuickEdit Anti-Pause: ' + $(if ($quickEditGuarded) {'Active'} else {'Unavailable'})) -ForegroundColor DarkGray
    Write-Host ''

    Import-Module SecureBoot -ErrorAction SilentlyContinue
    $actionItems = New-Object System.Collections.Generic.List[string]
    $advisories  = New-Object System.Collections.Generic.List[string]
    $blockerFound = $false

    # ------------------------------------------------------------------------
    # [1/8] UEFI BOOT MODE & SECURE BOOT STATE
    # ------------------------------------------------------------------------
    Set-TerminalProgress -State 1 -Percent 15
    $sbInfo = Get-SecureBootStateSafe
    if (-not $sbInfo.Supported) {
        Write-Host '[1/8] Secure Boot State   : UNSUPPORTED / LEGACY BIOS MODE' -ForegroundColor Red
        Write-Host ''
        Write-Host '============================================================================' -ForegroundColor Red
        Write-Host ' DEPLOYMENT BLOCKER: LEGACY BIOS / CSM MODE DETECTED' -ForegroundColor Red
        Write-Host '============================================================================' -ForegroundColor Red
        Write-Host 'REQUIRED REMEDIATION STEPS:' -ForegroundColor Yellow
        Write-Host '  1. Reboot into UEFI/BIOS Setup.' -ForegroundColor White
        Write-Host '  2. Disable Legacy Support / CSM and set Boot Mode to UEFI Native.' -ForegroundColor White
        Write-Host '  3. Enable Secure Boot, save changes, and reboot.' -ForegroundColor White
        Write-Host '  4. If OS disk is MBR, convert with mbr2gpt /convert /allowFullOS or re-image.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 1
        return
    }
    if ($sbInfo.Enabled) {
        $srcSuffix = if ($sbInfo.Source -ne 'Confirm-SecureBootUEFI') { " ($($sbInfo.Source))" } else { '' }
        Write-Host ('[1/8] Secure Boot State   : ENABLED (UEFI Native)' + $srcSuffix) -ForegroundColor Green
    } else {
        Write-Host '[1/8] Secure Boot State   : DISABLED IN UEFI FIRMWARE' -ForegroundColor Red
        $blockerFound = $true
        $actionItems.Add('ENABLE SECURE BOOT: Reboot into UEFI/BIOS Setup -> Security/Boot -> set Secure Boot to Enabled -> Save & Exit.')
    }

    # ------------------------------------------------------------------------
    # [2/8] UEFI FIRMWARE MODE (SetupMode)
    # ------------------------------------------------------------------------
    Set-TerminalProgress -State 1 -Percent 25
    try {
        $setupModeVar = Get-SecureBootUEFI -Name SetupMode -ErrorAction Stop
        $setupMode = $setupModeVar.Bytes[0]
        if ($setupMode -eq 0) {
            Write-Host '[2/8] UEFI Firmware Mode  : User/Deployed Mode (SetupMode = 0 - Ready)' -ForegroundColor Green
        } else {
            Write-Host '[2/8] UEFI Firmware Mode  : Setup Mode (SetupMode = 1 - Keys Unprovisioned)' -ForegroundColor Red
            $blockerFound = $true
            $actionItems.Add('RESTORE FACTORY SECURE BOOT KEYS: Firmware is in SetupMode (1). Enter UEFI/BIOS -> Secure Boot -> Restore Factory Keys / Install Default Keys -> Save & Reboot.')
        }
    } catch {
        Write-Host '[2/8] UEFI Firmware Mode  : Unable to query SetupMode variable' -ForegroundColor Yellow
    }

    # ------------------------------------------------------------------------
    # [3/8] TPM HARDWARE & SPECIFICATION VERSION (TPM 1.2 vs TPM 2.0)
    # ------------------------------------------------------------------------
    Set-TerminalProgress -State 1 -Percent 35
    $tpmSpec = $null
    $win32Tpm = $null
    try {
        $win32Tpm = @(Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftTpm' -ClassName 'Win32_Tpm' -ErrorAction Stop) | Select-Object -First 1
        if ($null -ne $win32Tpm -and ($win32Tpm.PSObject.Properties.Name -contains 'SpecVersion') -and -not [string]::IsNullOrEmpty($win32Tpm.SpecVersion)) {
            $tpmSpec = ([string]$win32Tpm.SpecVersion).Split(',')[0].Trim()
        }
    } catch { }

    $tpmQueried = $false
    $tpmPresent = $false
    $tpmReady   = $false
    try {
        $tpm = Get-Tpm -ErrorAction Stop
        $tpmPresent = [bool]$tpm.TpmPresent
        $tpmReady   = [bool]$tpm.TpmReady
        $tpmQueried = $true
    } catch {
        # Fallback: Win32_Tpm CIM properties when Get-Tpm module is absent/unavailable
        if ($null -ne $win32Tpm) {
            $tpmQueried = $true
            $tpmPresent = $true
            $en = ($win32Tpm.PSObject.Properties.Name -contains 'IsEnabled_InitialValue') -and [bool]$win32Tpm.IsEnabled_InitialValue
            $ac = ($win32Tpm.PSObject.Properties.Name -contains 'IsActivated_InitialValue') -and [bool]$win32Tpm.IsActivated_InitialValue
            $tpmReady = ($en -and $ac)
        }
    }

    if ($tpmQueried) {
        $specLabel = if ($tpmSpec) { "TPM $tpmSpec" } else { 'TPM (Spec Unknown)' }
        if ($tpmPresent -and $tpmReady) {
            if ($tpmSpec -and $tpmSpec -notmatch '^2\.') {
                Write-Host ("[3/8] TPM Readiness       : PRESENT & READY ($specLabel - Windows 10 compatible; TPM 2.0 required for Windows 11)") -ForegroundColor Yellow
                $advisories.Add("TPM $tpmSpec detected. UEFI Secure Boot 2023 CA updates work on Windows 10, but Windows 11 requires TPM 2.0.")
            } else {
                Write-Host ("[3/8] TPM Readiness       : PRESENT & READY ($specLabel)") -ForegroundColor Green
            }
        } elseif ($tpmPresent -and -not $tpmReady) {
            Write-Host ("[3/8] TPM Readiness       : PRESENT BUT NOT INITIALIZED ($specLabel, TpmReady = False)") -ForegroundColor Yellow
            $advisories.Add('TPM is present but not initialized. Run Initialize-Tpm in elevated PowerShell or enable/clear TPM in UEFI/BIOS if required for BitLocker or Windows 11.')
        } else {
            Write-Host '[3/8] TPM Readiness       : NOT DETECTED OR DISABLED IN BIOS' -ForegroundColor Yellow
            if ($os.IsWin11) {
                $advisories.Add('TPM 2.0 is not detected on this Windows 11 device. Enable TPM 2.0 in UEFI/BIOS for BitLocker PCR[7] and full platform compliance.')
            } else {
                $advisories.Add('No TPM detected (advisory only on Windows 10; UEFI Secure Boot 2023 CA updates can still proceed without TPM).')
            }
        }
    } else {
        Write-Host '[3/8] TPM Readiness       : Unable to query TPM status' -ForegroundColor Yellow
    }

    # ------------------------------------------------------------------------
    # [4/8] ENROLLED UEFI DB CERTIFICATES (OS BOOT & 3RD-PARTY / OPTION ROM)
    # ------------------------------------------------------------------------
    Set-TerminalProgress -State 1 -Percent 48
    $has2011 = $false
    $has2023 = $false
    $has3p2011 = $false
    $has3p2023 = $false
    $hasOptRom2023 = $false
    try {
        $dbBytes = (Get-SecureBootUEFI -Name db -ErrorAction Stop).Bytes
        $dbText  = [System.Text.Encoding]::ASCII.GetString($dbBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbBytes)
        $has2011       = $dbText -match 'Microsoft Windows Production PCA 2011'
        $has2023       = $dbText -match 'Windows UEFI CA 2023'
        $has3p2011     = $dbText -match 'Microsoft Corporation UEFI CA 2011'
        $has3p2023     = $dbText -match 'Microsoft UEFI CA 2023'
        $hasOptRom2023 = $dbText -match 'Microsoft Option ROM UEFI CA 2023'

        Write-Host '[4/8] Enrolled UEFI DB Certificates (Boot & Option ROM Trust):'
        Write-Host ('      - 2011 OS Cert    (Microsoft Windows Production PCA 2011) : ' + $(if ($has2011) {'PRESENT (expires Oct 2026)'} else {'ABSENT'})) -ForegroundColor $(if ($has2011) {'Green'} else {'Gray'})
        Write-Host ('      - 2023 OS Cert    (Windows UEFI CA 2023)                  : ' + $(if ($has2023) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($has2023) {'Green'} else {'Yellow'})
        Write-Host ('      - 2011 3P/OptROM  (Microsoft Corporation UEFI CA 2011)    : ' + $(if ($has3p2011) {'PRESENT (expires Jun 2026)'} else {'NOT PRESENT (3P CA optional)'})) -ForegroundColor $(if ($has3p2011) {'Cyan'} else {'DarkGray'})
        Write-Host ('      - 2023 3P UEFI CA (Microsoft UEFI CA 2023)                : ' + $(if ($has3p2023) {'PRESENT'} else { $(if ($has3p2011) {'MISSING'} else {'N/A (no 2011 3P CA)'}) })) -ForegroundColor $(if ($has3p2023) {'Green'} elseif ($has3p2011) {'Yellow'} else {'DarkGray'})
        Write-Host ('      - 2023 Option ROM (Microsoft Option ROM UEFI CA 2023)     : ' + $(if ($hasOptRom2023) {'PRESENT'} else { $(if ($has3p2011) {'MISSING'} else {'N/A (no 2011 3P CA)'}) })) -ForegroundColor $(if ($hasOptRom2023) {'Green'} elseif ($has3p2011) {'Yellow'} else {'DarkGray'})
    } catch {
        Write-Host ('[4/8] Enrolled UEFI DB Certificates: ERROR reading db (' + $_.Exception.Message + ')') -ForegroundColor Red
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 3
        return
    }

    # ------------------------------------------------------------------------
    # [5/8] ENROLLED UEFI KEK CERTIFICATES (UPDATE AUTHORITY)
    # ------------------------------------------------------------------------
    Set-TerminalProgress -State 1 -Percent 60
    $kek2011 = $false
    $kek2023 = $false
    try {
        $kekBytes = (Get-SecureBootUEFI -Name KEK -ErrorAction Stop).Bytes
        $kekText  = [System.Text.Encoding]::ASCII.GetString($kekBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($kekBytes)
        $kek2011  = $kekText -match 'Microsoft Corporation KEK CA 2011'
        $kek2023  = $kekText -match 'Microsoft Corporation KEK 2K CA 2023'
        Write-Host '[5/8] Enrolled UEFI KEK Certificates (Update Authority):'
        Write-Host ('      - 2011 KEK        (Microsoft Corporation KEK CA 2011)     : ' + $(if ($kek2011) {'PRESENT (expires Jun 2026)'} else {'ABSENT'})) -ForegroundColor $(if ($kek2011) {'Green'} else {'Gray'})
        Write-Host ('      - 2023 KEK        (Microsoft Corporation KEK 2K CA 2023)  : ' + $(if ($kek2023) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($kek2023) {'Green'} else {'Yellow'})
    } catch {
        Write-Host '[5/8] Enrolled UEFI KEK Certificates: Unable to query KEK variable' -ForegroundColor Yellow
    }

    # ------------------------------------------------------------------------
    # [6/8] SERVICING STATUS, POLICY, PAYLOADS & TPM-WMI EVENT HISTORY
    # ------------------------------------------------------------------------
    Set-TerminalProgress -State 1 -Percent 72
    $sbPath   = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'
    $servPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'
    $attrPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing\DeviceAttributes'

    $availRaw      = Get-RegValueSafe -Path $sbPath   -Name 'AvailableUpdates'
    $availU32      = ConvertTo-UInt32Safe -Value $availRaw
    $optOut        = Get-RegValueSafe -Path $sbPath   -Name 'HighConfidenceOptOut'
    $muOptIn       = Get-RegValueSafe -Path $sbPath   -Name 'MicrosoftUpdateManagedOptIn'
    $availPolRaw   = Get-RegValueSafe -Path $servPath -Name 'AvailableUpdatesPolicy'
    $availPolU32   = ConvertTo-UInt32Safe -Value $availPolRaw
    $bucketConf    = Get-RegValueSafe -Path $servPath -Name 'BucketConfidenceLevel'
    $bucketId      = Get-RegValueSafe -Path $servPath -Name 'BucketId'
    $status        = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023Status'
    $capable       = Get-RegValueSafe -Path $servPath -Name 'WindowsUEFICA2023Capable'
    $errRaw        = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023Error'
    $errEvent      = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023ErrorEvent'

    $fwVer  = [string](Get-RegValueSafe -Path $attrPath -Name 'FirmwareVersion')
    $fwDate = [string](Get-RegValueSafe -Path $attrPath -Name 'FirmwareReleaseDate')
    if ([string]::IsNullOrEmpty($fwVer)) {
        try {
            $bios = @(Get-CimInstance -ClassName 'Win32_BIOS' -ErrorAction Stop) | Select-Object -First 1
            if ($null -ne $bios) {
                if ($bios.PSObject.Properties.Name -contains 'SMBIOSBIOSVersion') { $fwVer = [string]$bios.SMBIOSBIOSVersion }
                if ($bios.PSObject.Properties.Name -contains 'ReleaseDate' -and $null -ne $bios.ReleaseDate) { $fwDate = ([datetime]$bios.ReleaseDate).ToString('yyyy-MM-dd') }
            }
        } catch { }
    }
    if ([string]::IsNullOrEmpty($fwVer)) {
        $fwVer  = [string](Get-RegValueSafe -Path 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -Name 'BIOSVersion')
        $fwDate = [string](Get-RegValueSafe -Path 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -Name 'BIOSReleaseDate')
    }

    # Additive pending mask excludes 0x4000 (conditional modifier remains set after completion)
    $pendingAdditiveBits = ($null -ne $availU32) -and (($availU32 -band 0x1944) -ne 0)
    $revocationBits      = ($null -ne $availU32) -and (($availU32 -band 0x0682) -ne 0)
    $isStaged            = $pendingAdditiveBits -or ($status -eq 'InProgress')

    $sbTaskInfo = Get-SecureBootTaskSafe
    $sbDir      = Join-Path $env:WINDIR 'System32\SecureBootUpdates'
    $sbBins     = @(Get-ChildItem -Path $sbDir -Filter '*.bin' -ErrorAction SilentlyContinue)
    $hasWinCs   = Test-Path (Join-Path $env:SYS_DIR 'WinCsFlags.exe')

    $fwInfoEvent = $null
    $fwErrEvent  = $null
    try { $fwInfoEvent = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1801, 1808 } -MaxEvents 1 -ErrorAction SilentlyContinue } catch { }
    try { $fwErrEvent  = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1032, 1795, 1796, 1802, 1803 } -MaxEvents 1 -ErrorAction SilentlyContinue } catch { }

    $capableText = switch ($capable) {
        0 { '0 (Not yet enrolled / not capable)' }
        1 { '1 (Windows UEFI CA 2023 in DB; 2023 Boot Manager not yet active)' }
        2 { '2 (Windows UEFI CA 2023 in DB AND booting 2023-signed Boot Manager)' }
        default { if ($null -eq $capable) { 'Not Reported (older OS build or task has not run)' } else { [string]$capable } }
    }

    Write-Host '[6/8] Servicing Status, Policy, Firmware Telemetry & TPM-WMI Events:'
    if (-not [string]::IsNullOrEmpty($fwVer)) {
        $fwLabel = if (-not [string]::IsNullOrEmpty($fwDate)) { "$fwVer (Date: $fwDate)" } else { $fwVer }
        Write-Host ('      - OEM UEFI/BIOS Firmware : ' + $fwLabel) -ForegroundColor Gray
    }
    Write-Host ('      - UEFICA2023Status       : ' + $(if ($status) { $status } else { 'NotStarted / Not Reported' })) -ForegroundColor $(if ($status -eq 'Updated') {'Green'} elseif ($status -eq 'InProgress') {'Cyan'} elseif ($status -eq 'Failed') {'Red'} else {'White'})
    Write-Host ('      - WindowsUEFICA2023Cap.  : ' + $capableText) -ForegroundColor $(if ($capable -eq 2) {'Green'} elseif ($capable -eq 1) {'Cyan'} else {'Yellow'})
    if ($null -ne $availU32) {
        $flagSummary = Format-AvailableUpdatesFlags -Mask $availU32
        Write-Host ('      - AvailableUpdates       : ' + ('0x{0:X4}' -f $availU32) + ' [' + $flagSummary + ']')
    } else {
        Write-Host '      - AvailableUpdates       : Not Set'
    }
    if ($null -ne $availPolU32) {
        Write-Host ('      - AvailableUpdatesPolicy : ' + ('0x{0:X4}' -f $availPolU32) + ' [' + (Format-AvailableUpdatesFlags -Mask $availPolU32) + ']') -ForegroundColor Cyan
    }
    if ($revocationBits) {
        Write-Host '      - [!] DBX REVOCATION BIT : Irreversible revocation/anti-rollback flag detected in AvailableUpdates!' -ForegroundColor Red
        $advisories.Add('DBX/SBAT/SVN revocation flag is staged in AvailableUpdates. Confirm Windows UEFI CA 2023 is enrolled and recovery/boot media is rebuilt before rebooting.')
    }
    if ($optOut -eq 1) {
        Write-Host '      - HighConfidenceOptOut   : 1 (Automatic Windows Update deployment opted out by policy)' -ForegroundColor Yellow
    } else {
        Write-Host '      - HighConfidenceOptOut   : Not Set / Allowed (0)' -ForegroundColor Green
    }
    if ($null -ne $muOptIn) {
        Write-Host ('      - MicrosoftUpdateManaged : ' + $muOptIn) -ForegroundColor Gray
    }
    if (-not [string]::IsNullOrEmpty([string]$bucketConf)) {
        $bSuffix = if (-not [string]::IsNullOrEmpty([string]$bucketId)) { " (BucketId: $bucketId)" } else { '' }
        Write-Host ('      - CFR Bucket Confidence  : ' + $bucketConf + $bSuffix) -ForegroundColor Gray
    }
    $winCsNote = if ($hasWinCs) { ' | WinCsFlags.exe: Present' } else { '' }
    if ($sbTaskInfo.Exists) {
        Write-Host ('      - Secure-Boot-Update Task: ' + $sbTaskInfo.State + ' | Payloads: ' + $sbBins.Count + ' .bin file(s)' + $winCsNote) -ForegroundColor $(if (-not $sbTaskInfo.Disabled -and $sbBins.Count -gt 0) {'Green'} else {'Yellow'})
    } else {
        Write-Host ('      - Secure-Boot-Update Task: NOT FOUND | Payloads: ' + $sbBins.Count + ' .bin file(s)' + $winCsNote) -ForegroundColor Yellow
        $advisories.Add('The \Microsoft\Windows\PI\Secure-Boot-Update task was not found. Install current Windows Cumulative Updates (or Windows 10 ESU/LTSC updates) before running Update-SecureBoot.cmd.')
    }

    if ($null -ne $fwInfoEvent) {
        $evtNote = if ($fwInfoEvent.Id -eq 1808) { '2023 CA Update Completed' } else { '2023 CA Available / Not Yet Applied to Firmware' }
        Write-Host ('      - Latest Status Event    : TPM-WMI Event ID ' + $fwInfoEvent.Id + ' (' + $evtNote + ' at ' + $fwInfoEvent.TimeCreated + ')') -ForegroundColor $(if ($fwInfoEvent.Id -eq 1808) {'Green'} else {'Cyan'})
    }
    if ($null -ne $fwErrEvent) {
        $errNote = switch ($fwErrEvent.Id) {
            1032 { 'BitLocker configuration blocked Secure Boot update' }
            1795 { 'UEFI firmware returned an error on variable write' }
            1796 { 'Unexpected error updating Secure Boot variable' }
            1802 { 'Blocked due to known OEM firmware safeguard issue' }
            1803 { 'Required OEM PK-signed KEK update not found for this device' }
            default { 'Secure Boot update error' }
        }
        Write-Host ('      - Latest Blocker Event   : TPM-WMI Event ID ' + $fwErrEvent.Id + ' (' + $errNote + ' at ' + $fwErrEvent.TimeCreated + ')') -ForegroundColor Yellow
        if ($fwErrEvent.Id -eq 1032) {
            $actionItems.Add('RESOLVE BITLOCKER BLOCK (Event ID 1032): Verify recovery key backup, then run Update-SecureBoot.cmd to suspend BitLocker (-RebootCount 0) before rebooting.')
        } else {
            $actionItems.Add('RESOLVE FIRMWARE EVENT (Event ID ' + $fwErrEvent.Id + ' - ' + $errNote + '): Install the latest OEM BIOS/UEFI firmware update, reboot once, then run Update-SecureBoot.cmd.')
        }
    }

    $errU32 = ConvertTo-UInt32Safe -Value $errRaw
    if ($null -ne $errU32 -and $errU32 -ne 0) {
        $hexErr = '0x{0:X8}' -f $errU32
        $errEvSuffix = if ($null -ne $errEvent -and [int]$errEvent -ne 0) { " (Event ID $errEvent)" } else { '' }
        Write-Host ('      - Last Servicing Error   : ' + $hexErr + $errEvSuffix) -ForegroundColor Red
        $actionItems.Add('RESOLVE SERVICING ERROR (' + $hexErr + $errEvSuffix + '): Previous Secure Boot update reported an error. Install latest OEM BIOS/UEFI firmware and Windows Cumulative Updates, then run Update-SecureBoot.cmd.')
    }

    # ------------------------------------------------------------------------
    # [7/8] ENDPOINT SECURITY & DEFENDER TAMPER PROTECTION
    # ------------------------------------------------------------------------
    Set-TerminalProgress -State 1 -Percent 84
    $avList = New-Object System.Collections.Generic.List[string]
    try {
        $scAv = @(Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop)
        foreach ($a in $scAv) {
            if ($null -ne $a -and ($a.PSObject.Properties.Name -contains 'displayName')) {
                $dn = [string]$a.displayName
                if (-not [string]::IsNullOrEmpty($dn) -and $dn -ne 'Windows Defender' -and $dn -ne 'Microsoft Defender Antivirus') {
                    if (-not $avList.Contains($dn)) { $avList.Add($dn) }
                }
            }
        }
    } catch { }

    $tpOn = $false
    $tpChecked = $false
    try {
        if (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) {
            $mp = Get-MpComputerStatus -ErrorAction Stop
            if ($null -ne $mp -and ($mp.PSObject.Properties.Name -contains 'IsTamperProtected')) {
                $tpOn = [bool]$mp.IsTamperProtected
                $tpChecked = $true
            }
        }
    } catch { }
    if (-not $tpChecked) {
        $tpVal = Get-RegValueSafe -Path 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Features' -Name 'TamperProtection'
        $tpOn  = ($tpVal -eq 5 -or $tpVal -eq 1)
    }

    Write-Host '[7/8] Endpoint Security & Tamper Protection:'
    if ($avList.Count -gt 0) {
        Write-Host ('      - Third-Party AV/EDR   : DETECTED (' + ($avList -join ', ') + ')') -ForegroundColor Yellow
    } else {
        Write-Host '      - Third-Party AV/EDR   : None detected (or SecurityCenter2 unavailable)' -ForegroundColor Green
    }
    Write-Host ('      - Defender Tamper Prot : ' + $(if ($tpOn) {'ENABLED'} else {'Off / Not Enforced'}))

    # ------------------------------------------------------------------------
    # [8/8] BITLOCKER / DEVICE ENCRYPTION & RECOVERY KEY CHECK
    # ------------------------------------------------------------------------
    Set-TerminalProgress -State 1 -Percent 92
    $bl = Get-BitLockerStatusSafe -Drive $env:SystemDrive
    $recText = if ($bl.HasRecoveryPassword -eq $true) { 'Recovery Password Protector PRESENT' } elseif ($bl.HasRecoveryPassword -eq $false) { 'NO Recovery Password Protector Found!' } else { 'Recovery Protector Not Verified' }
    Write-Host '[8/8] BitLocker / Device Encryption Check:'
    Write-Host ('      - System Drive (' + $env:SystemDrive + ')      : ' + $bl.Detail) -ForegroundColor $(if ($bl.Active) {'Yellow'} elseif ($bl.State -eq 'OffOrSuspended') {'Green'} else {'Yellow'})
    if ($bl.Active) {
        Write-Host ('      - Recovery Protector   : ' + $recText) -ForegroundColor $(if ($bl.HasRecoveryPassword -eq $true) {'Cyan'} else {'Red'})
    }

    # ------------------------------------------------------------------------
    # FINAL VERDICT & EXIT CODE CALCULATION
    # ------------------------------------------------------------------------
    $needs3p2023     = $has3p2011 -and (-not $has3p2023 -or -not $hasOptRom2023)
    $bootMgrReady    = if ($null -ne $capable) { [int]$capable -ge 2 } else { ($status -eq 'Updated') -or ($has2023 -and $kek2023) }
    $fully2023Ready  = $has2023 -and $kek2023 -and $bootMgrReady -and (-not $needs3p2023) -and (-not $isStaged)

    Write-Host ''
    Write-Host '============================================================================'
    if ($blockerFound) {
        Write-Host ' FINAL VERDICT: NOT READY - Hardware/Firmware blockers must be fixed first.' -ForegroundColor Red
        $script:ExitCode = 4
        Set-TerminalProgress -State 2 -Percent 100
    } elseif ($fully2023Ready) {
        if ($has2011) {
            Write-Host ' FINAL VERDICT: FULLY READY - 2023 DB, KEK 2023 & 2023 Boot Manager active.' -ForegroundColor Green
        } else {
            Write-Host ' FINAL VERDICT: FULLY READY - 2023-native Secure Boot trust chain active.' -ForegroundColor Cyan
        }
        $script:ExitCode = 0
        Set-TerminalProgress -State 1 -Percent 100
    } elseif ($isStaged) {
        Write-Host ' FINAL VERDICT: UPDATE STAGED - Reboot required to commit queued 2023 updates.' -ForegroundColor Cyan
        $actionItems.Add('REBOOT TO APPLY STAGED UPDATES: Connect AC power, ensure BitLocker is suspended/off with recovery key backed up, and perform 1-2 full restarts.')
        $script:ExitCode = 20
        Set-TerminalProgress -State 4 -Percent 100
    } elseif ($has2023) {
        Write-Host ' FINAL VERDICT: PARTIAL 2023 ENROLLMENT - DB cert present, remaining items pending.' -ForegroundColor Yellow
        $missingParts = New-Object System.Collections.Generic.List[string]
        if (-not $kek2023) { $missingParts.Add('KEK 2K CA 2023 (0x0004 / OEM BIOS)') }
        if (-not $bootMgrReady) { $missingParts.Add('2023-signed Boot Manager (0x0100)') }
        if ($needs3p2023) { $missingParts.Add('3rd-party / Option ROM 2023 CAs (0x5800)') }
        $actionItems.Add('COMPLETE 2023 ROLLOUT (' + ($missingParts -join ', ') + '): Run Update-SecureBoot.cmd using Mode 1 (0x5944) and check OEM BIOS updates.')
        $script:ExitCode = 10
        Set-TerminalProgress -State 4 -Percent 100
    } else {
        Write-Host ' FINAL VERDICT: ACTION NEEDED - Missing Windows UEFI CA 2023.' -ForegroundColor Yellow
        $actionItems.Add('ENROLL 2023 SECURE BOOT CERTIFICATES: Connect AC power, confirm BitLocker recovery key backup, and run Update-SecureBoot.cmd (1-2 reboots may be required).')
        $script:ExitCode = 10
        Set-TerminalProgress -State 4 -Percent 100
    }
    Write-Host '============================================================================'

    if ($avList.Count -gt 0 -and ($script:ExitCode -eq 10 -or $script:ExitCode -eq 20)) {
        Write-Host ''
        Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
        Write-Host (' [!] ENDPOINT SECURITY INTERFERENCE WARNING: ' + ($avList -join ', ')) -ForegroundColor Yellow
        Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
        Write-Host '  Third-party Endpoint Security / Tamper Protection can block writes to' -ForegroundColor White
        Write-Host '  HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot or UEFI NVRAM variables,' -ForegroundColor White
        Write-Host '  resulting in error 0x80070005 / 0xC0000022.' -ForegroundColor White
        Write-Host '  ACTION: If Update-SecureBoot.cmd fails with Access Denied, temporarily' -ForegroundColor Gray
        Write-Host '          pause Tamper Protection in your management console or enroll' -ForegroundColor Gray
        Write-Host '          2023 keys before deploying endpoint security/management agents.' -ForegroundColor Gray
        Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
    }

    if ($actionItems.Count -gt 0) {
        Write-Host ''
        Write-Host 'REQUIRED ACTION STEPS:' -ForegroundColor Yellow
        $i = 1
        foreach ($item in $actionItems) {
            Write-Host ('  ' + $i + '. ' + $item) -ForegroundColor White
            $i++
        }
    }

    if ($advisories.Count -gt 0) {
        Write-Host ''
        Write-Host 'ADVISORIES:' -ForegroundColor Cyan
        $j = 1
        foreach ($adv in $advisories) {
            Write-Host ('  ' + $j + '. ' + $adv) -ForegroundColor Gray
            $j++
        }
    }

    # Prominent BitLocker PCR[7] Warning when action or reboot is pending
    if ($script:ExitCode -eq 10 -or $script:ExitCode -eq 20) {
        Write-Host ''
        if ($bl.Active -or $bl.State -eq 'Unknown') {
            Write-Host '****************************************************************************' -ForegroundColor Red
            Write-Host '  [!] CRITICAL WARNING: BITLOCKER / DEVICE ENCRYPTION ACTIVE OR UNKNOWN ON ' -NoNewline -ForegroundColor White -BackgroundColor Red
            Write-Host ($env:SystemDrive + '  ') -ForegroundColor White -BackgroundColor Red
            Write-Host '****************************************************************************' -ForegroundColor Red
            Write-Host ('  Status Detected : ' + $bl.Detail) -ForegroundColor Yellow
            Write-Host ('  Recovery Key    : ' + $recText) -ForegroundColor $(if ($bl.HasRecoveryPassword -eq $true) {'Cyan'} else {'Red'})
            Write-Host ''
            Write-Host '  ACTION REQUIRED BEFORE REBOOTING:' -ForegroundColor Yellow
            Write-Host '  1. Verify your 48-digit BitLocker Recovery Key is safely backed up' -ForegroundColor White
            Write-Host '     (Entra ID / Active Directory / Microsoft Account / offline copy).' -ForegroundColor White
            Write-Host '  2. Run Update-SecureBoot.cmd (it prompts to suspend BitLocker across' -ForegroundColor White
            Write-Host '     reboots before staging Secure Boot certificate updates).' -ForegroundColor White
            Write-Host ''
            Write-Host '  WHY THIS MATTERS:' -ForegroundColor Red
            Write-Host '  - Updating UEFI DB/KEK or Boot Manager changes TPM PCR[7] measurements.' -ForegroundColor Gray
            Write-Host '  - Without suspending BitLocker first, Windows will prompt for the' -ForegroundColor Gray
            Write-Host '    48-digit BitLocker Recovery Key at startup.' -ForegroundColor Gray
            Write-Host '****************************************************************************' -ForegroundColor Red
        } else {
            Write-Host ('[BITLOCKER CHECK] Safe to proceed: BitLocker is OFF or SUSPENDED (' + $bl.Detail + ').') -ForegroundColor Green
        }
    }
}

try {
    try { $sleepGuarded = [SBCheckNative.ConsoleGuard]::PreventSleep() } catch { }
    try { $quickEditGuarded = [SBCheckNative.ConsoleGuard]::DisableQuickEdit([ref]$origConsoleMode) } catch { }
    Set-TerminalProgress -State 1 -Percent 5
    $null = Invoke-SecureBootAudit
} finally {
    Set-TerminalProgress -State 0 -Percent 0
    if ($quickEditGuarded) {
        try { [SBCheckNative.ConsoleGuard]::RestoreConsoleMode($origConsoleMode) } catch { }
    }
    if ($sleepGuarded) {
        try { [SBCheckNative.ConsoleGuard]::RestoreSleep() } catch { }
    }
}

exit $script:ExitCode
