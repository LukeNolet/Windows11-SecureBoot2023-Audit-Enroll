@echo off
setlocal EnableExtensions
:: Version: 2.0.0
:: Windows 10 & Windows 11 UEFI Secure Boot 2023 Certificate Enrollment Orchestrator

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
        choice /C YN /T 20 /D N /N /M "Switch to Windows Terminal for this enrollment? [Y/N] (20s, default No): "
        if not errorlevel 2 (
            "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "Set-StrictMode -Version 2.0; try { $q = [char]34; $cmd = Join-Path $env:SYS_DIR 'cmd.exe'; $wd = Split-Path -Parent $env:SCRIPT_PATH; $wdWt = if ($wd.EndsWith('\')) { $wd + '.' } else { $wd }; $wtPath = $env:SCRIPT_PATH.Replace(';', '\;'); $arg = '-d ' + $q + $wdWt + $q + ' ' + $q + $cmd + $q + ' /d /c ' + $q + $q + $wtPath + $q + $q; Start-Process -FilePath 'wt.exe' -ArgumentList $arg } catch { exit 1 }"
            if not errorlevel 1 exit /b 0
        )
        echo.
    )
)

:: Execute embedded Windows PowerShell 5.1 payload directly in memory (zero temp files)
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "$raw = [System.IO.File]::ReadAllText($env:SCRIPT_PATH); $m = '::___' + 'PS_BEGIN___'; $i = $raw.IndexOf($m); if ($i -lt 0) { exit 99 }; & ([scriptblock]::Create($raw.Substring($i + $m.Length)))"
set "UPD_EXIT=%ERRORLEVEL%"
echo.
pause
exit /b %UPD_EXIT%

::___PS_BEGIN___
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

# ============================================================================
#  SESSION-ONLY CONSOLE SAFETY (ZERO REGISTRY / POWER-PLAN MODIFICATIONS)
# ============================================================================
if (-not ('SBUpdateNative.ConsoleGuard' -as [type])) {
    $consoleGuardCs = @'
using System;
using System.Runtime.InteropServices;
namespace SBUpdateNative {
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

function Read-YesNoPrompt {
    param(
        [string]$Prompt
    )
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
        Version     = $verLabel
        BuildNumber = $buildNum
        FullBuild   = $fullBuild
        Arch        = $arch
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

function Suspend-BitLockerSafe {
    param([string]$Drive)

    # 1. Official BitLocker PowerShell cmdlet
    try {
        Import-Module BitLocker -ErrorAction Stop
        Suspend-BitLocker -MountPoint $Drive -RebootCount 0 -ErrorAction Stop | Out-Null
        return $true
    } catch { }

    # 2. manage-bde CLI (-rc 0 suspends indefinitely until re-enabled)
    try {
        $bdeExe = Join-Path $env:SYS_DIR 'manage-bde.exe'
        if (Test-Path $bdeExe) {
            & $bdeExe -protectors -disable $Drive -rc 0 > $null 2>&1
            if ($LASTEXITCODE -eq 0) { return $true }
        }
    } catch { }

    # 3. CIM Win32_EncryptableVolume.DisableKeyProtectors(0)
    try {
        $filter = "DriveLetter='" + $Drive.Replace("'", "''") + "'"
        $encVol = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -Filter $filter -ErrorAction Stop) | Select-Object -First 1
        if ($null -ne $encVol) {
            $res = Invoke-CimMethod -InputObject $encVol -MethodName 'DisableKeyProtectors' -Arguments @{ RebootCount = [uint32]0 } -ErrorAction Stop
            if ($null -ne $res -and $res.ReturnValue -eq 0) { return $true }
        }
    } catch { }

    return $false
}

$sleepGuarded = $false
$quickEditGuarded = $false
[uint32]$origConsoleMode = 0
$script:ExitCode = 0

function Invoke-SecureBootEnrollment {
    $os = Get-WindowsOsInfo
    $hostNameLabel = if ($script:IsWindowsTerminal) { 'Windows Terminal' } else { 'Windows Console Host' }

    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ' Windows 10 & 11 UEFI Secure Boot 2023 Certificate Enrollment v2.0.0' -ForegroundColor Cyan
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ('  OS / Build  : ' + $os.ProductName + ' ' + $os.Version + ' (Build ' + $os.FullBuild + ', ' + $os.Arch + ')') -ForegroundColor Gray
    Write-Host ('  Console Host: ' + $hostNameLabel + ' | Sleep Guard: ' + $(if ($sleepGuarded) {'Active'} else {'Unavailable'}) + ' | QuickEdit Anti-Pause: ' + $(if ($quickEditGuarded) {'Active'} else {'Unavailable'})) -ForegroundColor DarkGray
    Write-Host ''

    # ========================================================================
    # [CHECK 1/7] BITLOCKER / DEVICE ENCRYPTION & RECOVERY KEY BACKUP GATE
    # ========================================================================
    Set-TerminalProgress -State 1 -Percent 15
    Write-Host ('[CHECK 1/7] Checking BitLocker / Device Encryption on ' + $env:SystemDrive + '...')
    $bl = Get-BitLockerStatusSafe -Drive $env:SystemDrive

    if ($bl.Active) {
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
            return
        }
        if (-not (Read-YesNoPrompt -Prompt ('Suspend BitLocker protection on ' + $env:SystemDrive + ' now (indefinitely until manually re-enabled)?'))) {
            Write-Host '[ABORTED] BitLocker was left active. Re-run when ready to suspend.' -ForegroundColor Yellow
            $script:ExitCode = 2
            return
        }
        $suspended = Suspend-BitLockerSafe -Drive $env:SystemDrive
        $blVerify  = Get-BitLockerStatusSafe -Drive $env:SystemDrive
        if (-not $suspended -or $blVerify.Active) {
            Write-Host ('[ERROR] Failed to suspend BitLocker / Device Encryption on ' + $env:SystemDrive + '.') -ForegroundColor Red
            Write-Host '        On Windows Home (Device Encryption), pause or turn off Device Encryption' -ForegroundColor Gray
            Write-Host '        in Settings -> Privacy & security -> Device encryption, then retry.' -ForegroundColor Gray
            $script:ExitCode = 2
            return
        }
        Write-Host ('[PASS] BitLocker protection suspended on ' + $env:SystemDrive + ' until manually re-enabled.') -ForegroundColor Green
    } elseif ($bl.State -eq 'Unknown') {
        Write-Host ('[WARNING] Could not verify BitLocker / Device Encryption state (' + $bl.Detail + ').') -ForegroundColor Yellow
        if (-not (Read-YesNoPrompt -Prompt 'Confirm BitLocker/Device Encryption is OFF or SUSPENDED and your Recovery Key is backed up?')) {
            Write-Host '[ABORTED] Verify BitLocker status manually before proceeding.' -ForegroundColor Yellow
            $script:ExitCode = 2
            return
        }
        Write-Host '[CONFIRMED] Operator confirmed BitLocker / Recovery Key safety.' -ForegroundColor Cyan
    } else {
        Write-Host ('[PASS] BitLocker / Device Encryption is OFF or SUSPENDED (' + $bl.Detail + ').') -ForegroundColor Green
    }

    # ========================================================================
    # [CHECK 2/7] UEFI SECURE BOOT STATE, SETUP MODE & CERTIFICATE INVENTORY
    # ========================================================================
    Set-TerminalProgress -State 1 -Percent 30
    Write-Host '[CHECK 2/7] Verifying UEFI Secure Boot state, SetupMode, and current certificates...'
    Import-Module SecureBoot -ErrorAction SilentlyContinue

    $sbInfo = Get-SecureBootStateSafe
    if (-not $sbInfo.Supported) {
        Write-Host '[BLOCKED] Secure Boot is unsupported or system is booted in Legacy/CSM mode.' -ForegroundColor Red
        Write-Host '          Switch firmware from Legacy/CSM to UEFI Native mode before proceeding.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 3
        return
    }
    if (-not $sbInfo.Enabled) {
        Write-Host '[BLOCKED] Secure Boot is currently DISABLED in UEFI firmware.' -ForegroundColor Red
        Write-Host '          Enable Secure Boot in UEFI/BIOS settings before proceeding.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 4
        return
    }

    try {
        $setupMode = (Get-SecureBootUEFI -Name SetupMode -ErrorAction Stop).Bytes[0]
        if ($setupMode -ne 0) {
            Write-Host '[BLOCKED] UEFI Secure Boot is in SetupMode (SetupMode = 1).' -ForegroundColor Red
            Write-Host '          Restore factory default Secure Boot keys in UEFI/BIOS settings so' -ForegroundColor Gray
            Write-Host '          SetupMode returns to 0 (User Mode) before enrolling Microsoft keys.' -ForegroundColor Gray
            Set-TerminalProgress -State 2 -Percent 100
            $script:ExitCode = 8
            return
        }
    } catch {
        Write-Host '[WARN] Could not query UEFI SetupMode variable; continuing...' -ForegroundColor Yellow
    }

    $has2011       = $false
    $has2023       = $false
    $has3p2011     = $false
    $has3p2023     = $false
    $hasOptRom2023 = $false
    $kek2023       = $false

    try {
        $dbBytes       = (Get-SecureBootUEFI -Name db -ErrorAction Stop).Bytes
        $dbText        = [System.Text.Encoding]::ASCII.GetString($dbBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbBytes)
        $has2011       = $dbText -match 'Microsoft Windows Production PCA 2011'
        $has2023       = $dbText -match 'Windows UEFI CA 2023'
        $has3p2011     = $dbText -match 'Microsoft Corporation UEFI CA 2011'
        $has3p2023     = $dbText -match 'Microsoft UEFI CA 2023'
        $hasOptRom2023 = $dbText -match 'Microsoft Option ROM UEFI CA 2023'
    } catch {
        Write-Host ('[WARN] Could not parse UEFI db variable: ' + $_.Exception.Message) -ForegroundColor Yellow
    }

    try {
        $kekBytes = (Get-SecureBootUEFI -Name KEK -ErrorAction Stop).Bytes
        $kekText  = [System.Text.Encoding]::ASCII.GetString($kekBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($kekBytes)
        $kek2023  = $kekText -match 'Microsoft Corporation KEK 2K CA 2023'
    } catch { }

    $servPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'
    $capable  = Get-RegValueSafe -Path $servPath -Name 'WindowsUEFICA2023Capable'
    $status   = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023Status'

    $needs3p2023    = $has3p2011 -and (-not $has3p2023 -or -not $hasOptRom2023)
    $bootMgrReady   = if ($null -ne $capable) { [int]$capable -ge 2 } else { ($status -eq 'Updated') }
    $fullyCompliant = $has2023 -and $kek2023 -and $bootMgrReady -and (-not $needs3p2023)

    if ($fullyCompliant) {
        Write-Host '[SKIP] Device ALREADY has Windows UEFI CA 2023, KEK 2K CA 2023, and the 2023 Boot Manager active.' -ForegroundColor Cyan
        Write-Host '       No changes needed. Exiting cleanly.' -ForegroundColor Gray
        Set-TerminalProgress -State 1 -Percent 100
        $script:ExitCode = 0
        return
    }
    Write-Host ('[PASS] Secure Boot ENABLED (User Mode). DB 2023: ' + $has2023 + ' | KEK 2023: ' + $kek2023 + ' | BootMgr Capable: ' + $(if ($null -ne $capable) { $capable } else { 'N/A' })) -ForegroundColor Green

    # ========================================================================
    # [CHECK 3/7] SERVICING TASK & 2023 CA PAYLOAD BINARIES ON DISK
    # ========================================================================
    Set-TerminalProgress -State 1 -Percent 42
    Write-Host '[CHECK 3/7] Verifying Secure-Boot-Update scheduled task and 2023 CA payloads...'

    $sbTaskInfo = Get-SecureBootTaskSafe
    if (-not $sbTaskInfo.Exists) {
        Write-Host '[BLOCKED] Scheduled task \Microsoft\Windows\PI\Secure-Boot-Update is missing.' -ForegroundColor Red
        Write-Host '          Install current Windows Cumulative Updates (or Windows 10 ESU/LTSC updates), reboot, and retry.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 9
        return
    }
    if ($sbTaskInfo.Disabled) {
        Write-Host '[BLOCKED] Scheduled task \Microsoft\Windows\PI\Secure-Boot-Update is DISABLED.' -ForegroundColor Red
        Write-Host '          Enable the scheduled task first, then re-run this script.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 12
        return
    }

    $sbDir   = Join-Path $env:WINDIR 'System32\SecureBootUpdates'
    $allBins = @(Get-ChildItem -Path $sbDir -Filter '*.bin' -ErrorAction SilentlyContinue)
    $caBins  = @($allBins | Where-Object { $_.Name -notmatch '^dbxupdate' })
    if ($allBins.Count -eq 0 -or $caBins.Count -eq 0) {
        Write-Host ('[BLOCKED] Required 2023 CA update payloads are missing from ' + $sbDir + '.') -ForegroundColor Red
        if ($allBins.Count -gt 0) {
            Write-Host ('          Found only: ' + (($allBins | ForEach-Object { $_.Name }) -join ', ')) -ForegroundColor Yellow
        }
        Write-Host '          Install current Windows Cumulative Updates (or Windows 10 ESU/LTSC updates), reboot, and retry.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 9
        return
    }
    Write-Host ('[PASS] Task ready (' + $sbTaskInfo.State + '); ' + $allBins.Count + ' payload file(s) found (' + (($caBins | Select-Object -First 4 | ForEach-Object { $_.Name }) -join ', ') + ').') -ForegroundColor Green

    # ========================================================================
    # [CHECK 4/7] PENDING OS REBOOT & SAME-REBOOT OEM BIOS UPDATE GUARD
    # ========================================================================
    Set-TerminalProgress -State 1 -Percent 54
    Write-Host '[CHECK 4/7] Checking pending Windows reboots and firmware capsule state...'

    $pendingReboot = $false
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $pendingReboot = $true }
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $pendingReboot = $true }
    if ($pendingReboot) {
        Write-Host '[BLOCKED] A Windows reboot is already pending from prior updates/drivers.' -ForegroundColor Red
        Write-Host '          Reboot the device first so UEFI capsule/NVRAM queues are clear.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 5
        return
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
        return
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
        return
    }

    # ========================================================================
    # [CHECK 5/7] DEPLOYMENT MODE SELECTION (ADDITIVE ONLY - ZERO DBX REVOCATION)
    # ========================================================================
    Set-TerminalProgress -State 1 -Percent 65
    Write-Host ''
    Write-Host '[CHECK 5/7] Select Secure Boot 2023 Deployment Mode'
    Write-Host '----------------------------------------------------------------------------'
    Write-Host '  [1] Full 2023 CA, KEK & Boot Manager (0x5944 - Microsoft Recommended)' -ForegroundColor Green
    Write-Host '      Adds Windows UEFI CA 2023 (0x0040), KEK 2K CA 2023 (0x0004),' -ForegroundColor Gray
    Write-Host '      conditional 3rd-party/Option ROM 2023 CAs (0x4000|0x1000|0x0800),' -ForegroundColor Gray
    Write-Host '      and 2023-signed Boot Manager (0x0100).' -ForegroundColor Gray
    Write-Host '  [2] Windows UEFI CA 2023 DB Only (0x0040 - Minimal / Legacy Win10)' -ForegroundColor Cyan
    Write-Host '      Adds Windows UEFI CA 2023 to UEFI db only.' -ForegroundColor Gray
    Write-Host '  [Q] Cancel and exit without modifying the registry' -ForegroundColor Yellow
    Write-Host '  NOTE: This toolkit NEVER sets irreversible DBX revocation flags' -ForegroundColor White
    Write-Host '        (0x0002, 0x0080, 0x0200, 0x0400).' -ForegroundColor White
    Write-Host '----------------------------------------------------------------------------'

    [uint32]$targetMask = 0
    $modeLabel = ''
    while ($true) {
        $choice = Read-Host -Prompt 'Select deployment mode [1 / 2 / Q]'
        if ($null -eq $choice) { $choice = 'Q' }
        $c = $choice.Trim().ToUpperInvariant()
        if ($c -eq '1') {
            $targetMask = [uint32]0x5944
            $modeLabel  = 'Full 2023 CA + KEK + Boot Manager (0x5944)'
            break
        } elseif ($c -eq '2') {
            $targetMask = [uint32]0x0040
            $modeLabel  = 'Windows UEFI CA 2023 DB Only (0x0040)'
            break
        } elseif ($c -eq 'Q') {
            Write-Host '[ABORTED] Cancelled by operator before registry staging.' -ForegroundColor Yellow
            $script:ExitCode = 6
            return
        }
        Write-Host '  Please enter 1, 2, or Q.' -ForegroundColor Yellow
    }

    if ($targetMask -eq [uint32]0x0040 -and $has2023) {
        Write-Host '[SKIP] Windows UEFI CA 2023 is ALREADY enrolled in UEFI db. No 0x0040 update needed.' -ForegroundColor Cyan
        Write-Host '       Tip: Re-run and choose Mode 1 (0x5944) if KEK 2023 or 2023 Boot Manager is still needed.' -ForegroundColor Gray
        Set-TerminalProgress -State 1 -Percent 100
        $script:ExitCode = 0
        return
    }
    Write-Host ('[SELECTED] ' + $modeLabel) -ForegroundColor Cyan

    # ========================================================================
    # [CHECK 6/7] HUMAN ACCOUNTABILITY CHECK - AC POWER VERIFICATION
    # ========================================================================
    Set-TerminalProgress -State 1 -Percent 75
    Write-Host ''
    Write-Host '[CHECK 6/7] Human Accountability Check - AC Power / UPS Verification'
    Write-Host '----------------------------------------------------------------------------'
    Write-Host '  WARNING: UEFI NVRAM variable writes occur during the next reboot.' -ForegroundColor Yellow
    Write-Host '           Losing power mid-write can corrupt UEFI boot variables.' -ForegroundColor Yellow
    Write-Host '           Confirm the device is connected to reliable AC wall power / UPS.' -ForegroundColor White
    Write-Host '----------------------------------------------------------------------------'
    if (-not (Read-YesNoPrompt -Prompt 'Is this device physically connected to reliable AC power / UPS?')) {
        Write-Host '[ABORTED] Connect reliable AC power and re-run this script.' -ForegroundColor Yellow
        $script:ExitCode = 6
        return
    }
    Write-Host '[CONFIRMED] Operator confirmed AC power is connected.' -ForegroundColor Green
    Write-Host ''

    # ========================================================================
    # [CHECK 7/7] BITWISE MERGE AVAILABLEUPDATES & TRIGGER SERVICING TASK
    # ========================================================================
    Set-TerminalProgress -State 1 -Percent 82
    Write-Host ('[CHECK 7/7] Merging ' + ('0x{0:X4}' -f $targetMask) + ' into AvailableUpdates and triggering servicing task...')

    $sbPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'
    try {
        if (-not (Test-Path $sbPath)) { New-Item -Path $sbPath -Force | Out-Null }
        $curRaw = Get-RegValueSafe -Path $sbPath -Name 'AvailableUpdates'
        $curU32 = ConvertTo-UInt32Safe -Value $curRaw
        [uint32]$newVal = if ($null -ne $curU32) { [uint32]($curU32 -bor $targetMask) } else { $targetMask }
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
            $schExe = Join-Path $env:SYS_DIR 'schtasks.exe'
            & $schExe /run /tn '\Microsoft\Windows\PI\Secure-Boot-Update' > $null 2>&1
            if ($LASTEXITCODE -eq 0) { $taskTriggered = $true }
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

    # ========================================================================
    # DIAGNOSTIC STATUS, TPM-WMI EVENTS & ERROR DECODER
    # ========================================================================
    Set-TerminalProgress -State 1 -Percent 98
    Write-Host ''
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ' DIAGNOSTIC STATUS & ERROR CODE REPORT' -ForegroundColor Cyan
    Write-Host '============================================================================' -ForegroundColor Cyan

    $availAfter = ConvertTo-UInt32Safe -Value (Get-RegValueSafe -Path $sbPath -Name 'AvailableUpdates')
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
    try { $evtInfo = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1801, 1808 } -MaxEvents 1 -ErrorAction SilentlyContinue } catch { }
    try { $evtErr  = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1032, 1795, 1796, 1802, 1803 } -MaxEvents 1 -ErrorAction SilentlyContinue } catch { }

    if ($null -eq $availAfter -or $availAfter -eq 0) {
        $availDisplay = '0x0000 (Cleared / Processed)'
    } elseif (($availAfter -band 0x1944) -ne 0) {
        $availDisplay = ('0x{0:X4}' -f $availAfter) + ' (Pending Reboot: ' + (Format-AvailableUpdatesFlags -Mask $availAfter) + ')'
    } else {
        $availDisplay = ('0x{0:X4}' -f $availAfter) + ' (Additive flags processed: ' + (Format-AvailableUpdatesFlags -Mask $availAfter) + ')'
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
        Write-Host ('  Latest Blocker Event    : TPM-WMI Event ID ' + $evtErr.Id + ' (at ' + $evtErr.TimeCreated + ')') -ForegroundColor Yellow
    }

    $errU32 = ConvertTo-UInt32Safe -Value $errCodeRaw
    if ($null -ne $errU32 -and $errU32 -ne 0) {
        $hex = '0x{0:X8}' -f $errU32
        $evSuffix = if ($null -ne $errEvId -and [int]$errEvId -ne 0) { " | Event ID: $errEvId" } else { '' }
        Write-Host ('  UEFICA2023Error Code    : ' + $hex + ' (Raw: ' + $errCodeRaw + $evSuffix + ')') -ForegroundColor Red
        $desc = switch ($hex) {
            '0x80070002' { 'FILE NOT FOUND: Required payload file missing from C:\Windows\System32\SecureBootUpdates. Install latest Cumulative Update.' }
            '0x80070005' { 'ACCESS DENIED: Firmware or Endpoint Security Tamper Protection blocked NVRAM/registry write access.' }
            '0x80070013' { 'WRITE PROTECTED: UEFI NVRAM variable storage is locked or read-only in firmware settings.' }
            '0x80070057' { 'INVALID PARAMETER: UEFI firmware rejected the signed update payload structure. Update OEM BIOS/UEFI firmware first.' }
            '0x80070490' { 'ELEMENT NOT FOUND: Required KEK (Key Exchange Key) or baseline Secure Boot variable is missing from firmware.' }
            '0x800705B4' { 'TIMEOUT: UEFI firmware servicing call timed out before completing.' }
            '0xC0000022' { 'STATUS_ACCESS_DENIED: Kernel/UEFI driver refused SetFirmwareEnvironmentVariable. Check BIOS Secure Boot lock or Tamper Protection.' }
            '0xC00000BB' { 'STATUS_NOT_SUPPORTED: System UEFI firmware does not support runtime Secure Boot variable updates via OS.' }
            '0xC000000D' { 'STATUS_INVALID_PARAMETER: Firmware rejected the signature format. Install latest OEM BIOS/UEFI firmware first.' }
            '0x800F081F' { 'CBS_E_SOURCE_MISSING: Windows servicing payload files for 2023 CA are missing from WinSxS. Install latest Cumulative Update.' }
            default      { 'UNMAPPED ERROR: Check Event Viewer -> Windows Logs -> System (Source: Microsoft-Windows-TPM-WMI, Event IDs 1032, 1795, 1796, 1801, 1802, 1803) for details.' }
        }
        Write-Host ('  Detailed Explanation    : ' + $desc) -ForegroundColor Yellow
    } else {
        Write-Host '  UEFICA2023Error Code    : 0x00000000 (No errors reported)' -ForegroundColor Green
    }

    Write-Host ''
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Green
    Write-Host ' NEXT STEPS:' -ForegroundColor Green
    Write-Host ' 1. Perform a full Restart (not Fast Startup Shutdown) while on AC power.' -ForegroundColor White
    Write-Host ' 2. On many OEM models, TWO full restarts are required to commit KEK, DB,' -ForegroundColor White
    Write-Host '    and the 2023-signed Windows Boot Manager.' -ForegroundColor White
    Write-Host ' 3. Run Check-SecureBoot2023.cmd after rebooting to confirm full readiness.' -ForegroundColor White
    Write-Host ' 4. Re-enable BitLocker once verified:' -ForegroundColor White
    Write-Host ('    manage-bde -protectors -enable ' + $env:SystemDrive) -ForegroundColor Cyan
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Green
    Set-TerminalProgress -State 1 -Percent 100
    $script:ExitCode = 0
}

try {
    try { $sleepGuarded = [SBUpdateNative.ConsoleGuard]::PreventSleep() } catch { }
    try { $quickEditGuarded = [SBUpdateNative.ConsoleGuard]::DisableQuickEdit([ref]$origConsoleMode) } catch { }
    Set-TerminalProgress -State 1 -Percent 5
    $null = Invoke-SecureBootEnrollment
} finally {
    Set-TerminalProgress -State 0 -Percent 0
    if ($quickEditGuarded) {
        try { [SBUpdateNative.ConsoleGuard]::RestoreConsoleMode($origConsoleMode) } catch { }
    }
    if ($sleepGuarded) {
        try { [SBUpdateNative.ConsoleGuard]::RestoreSleep() } catch { }
    }
}

exit $script:ExitCode
