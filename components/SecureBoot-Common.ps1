# ============================================================================
# Component : SecureBoot-Common
# Version   : 4.4.0
# Requires  : Windows PowerShell 5.1, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-SessionGuards.ps1,
#             Toolkit-Activity.ps1
# Purpose   : Read-only helpers shared by every Secure Boot 2023 script (main and
#             compat tracks, check and update): registry reads, OS and track
#             detection, Secure Boot / firmware state, scheduled task state,
#             BitLocker status (3 layers), UEFI db/KEK certificate inventory,
#             Windows Configuration System (WinCS) query and error-code text.
#             Nothing here changes the system.
# Docs      : Registry keys: support.microsoft.com "Registry key updates for
#             Secure Boot: Windows devices with IT-managed updates".
#             Events: Microsoft KB5016061. WinCS: "Windows Configuration System
#             (WinCS) APIs for Secure Boot".
# ============================================================================
Set-StrictMode -Version 2.0

# Track settings. Each launcher sets $script:SbTrack ('Main' or 'Compat') before
# calling Initialize-SbTrack.
$script:SbTrack        = 'Main'
$script:SbCheckScript  = 'Check-SecureBoot2023.cmd'
$script:SbUpdateScript = 'Update-SecureBoot.cmd'
$script:SbLegacyScript = 'legacy-bios\Check-LegacyBios-UefiReadiness.cmd'
$script:SbMainMinBuild = 26200
$script:ExitCode       = 0

function Initialize-SbTrack {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('Main', 'Compat')]
        [string]$Track
    )
    $script:SbTrack = $Track
    if ($Track -eq 'Main') {
        $script:SbCheckScript  = 'Check-SecureBoot2023.cmd'
        $script:SbUpdateScript = 'Update-SecureBoot.cmd'
    } else {
        $script:SbCheckScript  = 'Check-SecureBoot2023-Compat.cmd'
        $script:SbUpdateScript = 'Update-SecureBoot-Compat.cmd'
    }
}

function Set-SbProgress {
    # Running indicator. State 1 (normal) moves the Toolkit-Activity percent, which
    # drives the window-title heartbeat and the Windows Terminal taskbar. States 2
    # (error) and 4 (warning) colour the taskbar directly at the end of a run.
    param(
        [int]$State,
        [int]$Percent = 0
    )
    if ($State -eq 1) {
        Write-ToolkitActivityStatus -Percent $Percent
    } else {
        Set-ToolkitTaskbarProgress -State $State -Percent $Percent
    }
}

function Test-SbTrackMatchesOs {
    # Returns $true when this script's track fits the running Windows build.
    # Otherwise prints which script to run instead and sets exit code 11.
    param(
        [Parameter(Mandatory = $true)]
        $OsInfo,
        [Parameter(Mandatory = $true)]
        [ValidateSet('Check', 'Update')]
        [string]$Kind
    )
    $b = [int]$OsInfo.BuildNumber
    $other = ''
    if ($b -lt 10240) {
        Write-Host ('[UNSUPPORTED OS] Build ' + $OsInfo.FullBuild + ' is older than Windows 10. Windows 10 (1507 or later) or Windows 11 is required.') -ForegroundColor Red
        Set-SbProgress -State 2 -Percent 100
        $script:ExitCode = 11
        return $false
    }
    if ($script:SbTrack -eq 'Main' -and $b -lt $script:SbMainMinBuild) {
        $other = if ($Kind -eq 'Check') { 'Check-SecureBoot2023-Compat.cmd' } else { 'Update-SecureBoot-Compat.cmd' }
        Write-Host ('[WRONG SCRIPT] This script is for Windows 11 25H2 and newer (build ' + $script:SbMainMinBuild + '+).') -ForegroundColor Yellow
    } elseif ($script:SbTrack -eq 'Compat' -and $b -ge $script:SbMainMinBuild) {
        $other = if ($Kind -eq 'Check') { 'Check-SecureBoot2023.cmd' } else { 'Update-SecureBoot.cmd' }
        Write-Host ('[WRONG SCRIPT] This script is for Windows 10 and Windows 11 24H2 and older (builds 10240-' + ($script:SbMainMinBuild - 1) + ').') -ForegroundColor Yellow
    }
    if ([string]::IsNullOrEmpty($other)) { return $true }
    Write-Host ('               Detected: ' + $OsInfo.ProductName + ' ' + $OsInfo.Version + ' (build ' + $OsInfo.FullBuild + ').') -ForegroundColor White
    Write-Host ('               Run ' + $other + ' from the same folder instead.') -ForegroundColor Cyan
    Set-SbProgress -State 2 -Percent 100
    $script:ExitCode = 11
    return $false
}

function Write-SbLegacyBiosRedirect {
    # Legacy BIOS / CSM: Secure Boot does not exist in this boot mode. Point to the
    # separate read-only readiness script and use exit code 3.
    Write-Host ''
    Write-Host '============================================================================' -ForegroundColor Red
    Write-Host ' LEGACY BIOS (CSM) BOOT MODE: Secure Boot is not available in this mode.' -ForegroundColor Red
    Write-Host '============================================================================' -ForegroundColor Red
    Write-Host ' Secure Boot 2023 certificates can only be installed after the PC boots in' -ForegroundColor White
    Write-Host ' UEFI mode. Run the separate read-only readiness check first:' -ForegroundColor White
    Write-Host ('   ' + $script:SbLegacyScript) -ForegroundColor Cyan
    Write-Host ' It checks the boot disk (MBR or GPT), mbr2gpt validation, BitLocker and' -ForegroundColor Gray
    Write-Host ' the Windows version, and lists the steps to switch to UEFI and Secure Boot.' -ForegroundColor Gray
    Set-SbProgress -State 2 -Percent 100
    $script:ExitCode = 3
}

function ConvertTo-SbUInt32Safe {
    param($Value)
    if ($null -eq $Value) { return $null }
    if ($Value -is [uint32]) { return $Value }
    try {
        return [BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$Value), 0)
    } catch {
        try { return [uint32]$Value } catch { return $null }
    }
}

function Format-SbAvailableUpdatesFlags {
    param([uint32]$Mask)
    $flags = New-Object System.Collections.Generic.List[string]
    if (($Mask -band 0x0004) -ne 0) { $flags.Add('0x0004 KEK 2K CA 2023') }
    if (($Mask -band 0x0040) -ne 0) { $flags.Add('0x0040 Windows UEFI CA 2023') }
    if (($Mask -band 0x0100) -ne 0) { $flags.Add('0x0100 2023-signed boot manager') }
    if (($Mask -band 0x0800) -ne 0) { $flags.Add('0x0800 Option ROM UEFI CA 2023') }
    if (($Mask -band 0x1000) -ne 0) { $flags.Add('0x1000 Microsoft UEFI CA 2023') }
    if (($Mask -band 0x4000) -ne 0) { $flags.Add('0x4000 only-if-2011-third-party-CA modifier') }
    if (($Mask -band 0x0002) -ne 0) { $flags.Add('0x0002 DBX revocation update') }
    if (($Mask -band 0x0080) -ne 0) { $flags.Add('0x0080 PCA 2011 revocation') }
    if (($Mask -band 0x0200) -ne 0) { $flags.Add('0x0200 boot manager SVN update') }
    if (($Mask -band 0x0400) -ne 0) { $flags.Add('0x0400 SBAT update') }
    if ($flags.Count -eq 0) { return 'None' }
    return ($flags -join ', ')
}

function Get-SbErrorDescription {
    param([string]$HexCode)
    switch ($HexCode) {
        '0x80070002' { return 'FILE NOT FOUND: Required payload missing from C:\Windows\System32\SecureBootUpdates. Install latest Cumulative Update.' }
        '0x80070005' { return 'ACCESS DENIED: Firmware or Endpoint Security Tamper Protection blocked NVRAM/registry write access.' }
        '0x80070013' { return 'WRITE PROTECTED: UEFI NVRAM variable storage is locked or read-only in firmware settings.' }
        '0x80070057' { return 'INVALID PARAMETER: UEFI firmware rejected the signed update payload. Update OEM BIOS/UEFI firmware first.' }
        '0x80070490' { return 'ELEMENT NOT FOUND: Required KEK or baseline Secure Boot variable is missing from firmware.' }
        '0x800705B4' { return 'TIMEOUT: UEFI firmware servicing call timed out before completing.' }
        '0xC0000022' { return 'STATUS_ACCESS_DENIED: Kernel/UEFI driver refused SetFirmwareEnvironmentVariable. Check BIOS lock or Tamper Protection.' }
        '0xC00000BB' { return 'STATUS_NOT_SUPPORTED: UEFI firmware does not support runtime Secure Boot variable updates via OS.' }
        '0xC000000D' { return 'STATUS_INVALID_PARAMETER: Firmware rejected the signature format. Install latest OEM BIOS/UEFI firmware first.' }
        '0x800F081F' { return 'CBS_E_SOURCE_MISSING: Windows servicing payload files for 2023 CA are missing from WinSxS. Install latest Cumulative Update.' }
        default      { return 'Not in this list: check Event Viewer > Windows Logs > System, source TPM-WMI (Event IDs 1032, 1795-1798, 1800-1803; see Microsoft KB5016061).' }
    }
}

function Get-SbOsInfo {
    # Adapter over the shared Get-ToolkitOsInfo (components/shared/Toolkit-OsInfo.ps1),
    # which reads the 64-bit CurrentVersion key and corrects the "Windows 10" ProductName
    # on Windows 11. Keeps the field names the Secure Boot scripts already use.
    $o = Get-ToolkitOsInfo
    $buildNum = [int]$o.Build
    $verLabel = [string]$o.DisplayVersion
    if ([string]::IsNullOrEmpty($verLabel)) {
        $verLabel = $(if ($buildNum -eq 10240) { '1507' } else { 'Build ' + $buildNum })
    }
    # Architecture from the shared Get-ToolkitOsInfo (native OS architecture from the
    # registry, so an x64 PowerShell under emulation on ARM64 still reports ARM64).
    $arch = [string](Get-ToolkitSafeProperty -InputObject $o -PropertyName 'Architecture' -DefaultValue '')
    if ([string]::IsNullOrEmpty($arch)) {
        $arch = 'Unknown'
        if ($env:PROCESSOR_ARCHITEW6432) { $arch = $env:PROCESSOR_ARCHITEW6432 } elseif ($env:PROCESSOR_ARCHITECTURE) { $arch = $env:PROCESSOR_ARCHITECTURE }
    }
    return New-Object PSObject -Property @{
        ProductName = [string]$o.ProductName
        Version     = $verLabel
        BuildNumber = $buildNum
        FullBuild   = [string]$o.FullBuild
        Arch        = $arch
        IsWin11     = ($buildNum -ge 22000 -and [string]$o.Family -ne 'Windows Server')
    }
}

function Get-SbStateSafe {
    # Firmware type first: HKLM\SYSTEM\CurrentControlSet\Control\PEFirmwareType is 1 for
    # Legacy BIOS and 2 for UEFI. On Legacy BIOS the SecureBoot\State key can still exist
    # with UEFISecureBootEnabled = 0, so it must not be read as "UEFI, Secure Boot off".
    $peFw = Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control' -Name 'PEFirmwareType'
    if ($null -ne $peFw -and [int]$peFw -eq 1) {
        return New-Object PSObject -Property @{ Supported = $false; Enabled = $false; Source = 'PEFirmwareType=1 (Legacy BIOS)' }
    }

    # Layer 1: SecureBoot PowerShell module
    try {
        $enabled = Confirm-SecureBootUEFI -ErrorAction Stop
        return New-Object PSObject -Property @{ Supported = $true; Enabled = [bool]$enabled; Source = 'Confirm-SecureBootUEFI' }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-SbStateSafe: ' + $_.Exception.Message) } }

    # Layer 2: SecureBoot\State registry value, then PEFirmwareType = 2 (UEFI)
    $sbRegVal = Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -Name 'UEFISecureBootEnabled'
    if ($null -ne $sbRegVal) {
        return New-Object PSObject -Property @{ Supported = $true; Enabled = ([int]$sbRegVal -eq 1); Source = 'Registry UEFISecureBootEnabled' }
    }
    if ($null -ne $peFw -and [int]$peFw -eq 2) {
        return New-Object PSObject -Property @{ Supported = $true; Enabled = $false; Source = 'PEFirmwareType=2 (UEFI)' }
    }
    return New-Object PSObject -Property @{ Supported = $false; Enabled = $false; Source = 'Not UEFI or not detectable' }
}

function Get-SbTaskSafe {
    # Layer 1: ScheduledTasks PowerShell module
    try {
        $t = Get-ScheduledTask -TaskPath '\Microsoft\Windows\PI\' -TaskName 'Secure-Boot-Update' -ErrorAction Stop
        if ($null -ne $t) {
            $st = [string]$t.State
            return New-Object PSObject -Property @{ Exists = $true; Disabled = ($st -eq 'Disabled'); State = $st; Source = 'ScheduledTasks' }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-SbTaskSafe: ' + $_.Exception.Message) } }

    # Layer 2: Native schtasks.exe CLI fallback (older/minimal Windows 10 builds)
    try {
        $schExe = Join-Path ([Environment]::SystemDirectory) 'schtasks.exe'
        if (Test-Path -LiteralPath $schExe) {
            $q = Invoke-ToolkitNativeCommand -FilePath $schExe -Arguments @('/query', '/tn', '\Microsoft\Windows\PI\Secure-Boot-Update', '/fo', 'LIST')
            $out = (@($q.Output) -join "`n")
            if ($q.ExitCode -eq 0) {
                $isDis = ($out -match '(?im)^\s*(Status|Scheduled Task State)\s*:\s*Disabled\b')
                $st = if ($isDis) { 'Disabled (schtasks)' } else { 'Present (schtasks)' }
                return New-Object PSObject -Property @{ Exists = $true; Disabled = $isDis; State = $st; Source = 'schtasks' }
            }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-SbTaskSafe: ' + $_.Exception.Message) } }

    return New-Object PSObject -Property @{ Exists = $false; Disabled = $false; State = 'NotFound'; Source = 'None' }
}

function Get-SbBitLockerStatus {
    # Adapter over the shared, read-only Get-ToolkitBitLockerState
    # (components/shared/Toolkit-BitLockerStatus.ps1: Win32_EncryptableVolume first, then
    # Get-BitLockerVolume; it never parses translated manage-bde text). Returns the shape
    # the Secure Boot gates use:
    #   Active ($true = protection on), State (On | OffOrSuspended | Unknown), Detail,
    #   HasRecoveryPassword ($true/$false, $null when unknown), RequiresBootInput, Source
    param([string]$Drive)
    $b = Get-ToolkitBitLockerState -MountPoint $Drive
    $state = 'Unknown'
    if ($b.ProtectionOn -eq $true) { $state = 'On' }
    elseif ($b.Protection -eq 'Off' -or $b.Protection -eq 'Suspended') { $state = 'OffOrSuspended' }
    $detail = 'Unable to query encryption state'
    if ($b.Found) { $detail = [string]$b.ConversionStatus + ' / Protection: ' + [string]$b.Protection + ' (' + [string]$b.Source + ')' }
    elseif (-not [string]::IsNullOrEmpty([string]$b.Error)) { $detail = $detail + ': ' + [string]$b.Error }
    $hasRec = $null
    if ($b.Found) { $hasRec = [bool]$b.HasRecoveryPassword }
    return New-Object PSObject -Property @{
        Active              = ($state -eq 'On')
        State               = $state
        Detail              = $detail
        HasRecoveryPassword = $hasRec
        RequiresBootInput   = [bool]$b.RequiresBootInput
        Source              = [string]$b.Source
    }
}

function Get-SbUefiCertInventory {
    $inv = New-Object PSObject -Property @{
        DbError       = $null
        Has2011       = $false
        Has2023       = $false
        Has3p2011     = $false
        Has3p2023     = $false
        HasOptRom2023 = $false
        KekQueried    = $false
        Kek2011       = $false
        Kek2023       = $false
        Needs3p2023   = $false
    }

    try {
        $dbVar = Get-SecureBootUEFI -Name db -ErrorAction Stop
        if ($null -eq $dbVar -or $null -eq $dbVar.Bytes -or $dbVar.Bytes.Length -eq 0) {
            throw 'UEFI db variable returned empty data'
        }
        $dbText = [System.Text.Encoding]::ASCII.GetString($dbVar.Bytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbVar.Bytes)
        $inv.Has2011       = ($dbText -match 'Microsoft Windows Production PCA 2011')
        $inv.Has2023       = ($dbText -match 'Windows UEFI CA 2023')
        $inv.Has3p2011     = ($dbText -match 'Microsoft Corporation UEFI CA 2011')
        $inv.Has3p2023     = ($dbText -match 'Microsoft UEFI CA 2023')
        $inv.HasOptRom2023 = ($dbText -match 'Microsoft Option ROM UEFI CA 2023')
        $inv.Needs3p2023   = ($inv.Has3p2011 -and (-not $inv.Has3p2023 -or -not $inv.HasOptRom2023))
    } catch {
        $inv.DbError = $_.Exception.Message
        return $inv
    }

    try {
        $kekVar = Get-SecureBootUEFI -Name KEK -ErrorAction Stop
        if ($null -ne $kekVar -and $null -ne $kekVar.Bytes -and $kekVar.Bytes.Length -gt 0) {
            $kekText = [System.Text.Encoding]::ASCII.GetString($kekVar.Bytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($kekVar.Bytes)
            $inv.KekQueried = $true
            $inv.Kek2011    = ($kekText -match 'Microsoft Corporation KEK CA 2011')
            $inv.Kek2023    = ($kekText -match 'Microsoft Corporation KEK 2K CA 2023')
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-SbUefiCertInventory: ' + $_.Exception.Message) } }

    return $inv
}


function Get-SbWinCsSecureBootStatus {
    # Windows Configuration System (WinCS) command line, documented by Microsoft for
    # Windows 10 1607/21H2/22H2 and Windows 11 23H2/24H2/25H2 (Oct 2025 updates or later).
    # Key F33E0C8E002 = Feature_AllKeysAndBootMgrByWinCS enabled, F33E0C8E001 = disabled.
    # Query only: this script never runs /apply.
    $winCsExe = Join-Path ([Environment]::SystemDirectory) 'WinCsFlags.exe'
    if (-not (Test-Path -LiteralPath $winCsExe)) {
        return New-Object PSObject -Property @{ Available = $false; Summary = 'WinCsFlags.exe not present (install current cumulative updates)' }
    }
    $res = Invoke-ToolkitNativeCommand -FilePath $winCsExe -Arguments @('/query', '--key', 'F33E0C8E002')
    $text = (@($res.Output) -join "`n")
    $current = ''
    $m = [regex]::Match($text, '(?im)^\s*Current Configuration\s*:?\s*(\S+)')
    if ($m.Success) { $current = $m.Groups[1].Value }
    if ($res.ExitCode -ne 0) {
        return New-Object PSObject -Property @{ Available = $true; Summary = ('present, query returned exit code ' + $res.ExitCode) }
    }
    if ($current -match 'F33E0C8E002') {
        return New-Object PSObject -Property @{ Available = $true; Summary = 'Feature_AllKeysAndBootMgrByWinCS ENABLED (F33E0C8E002)' }
    }
    if ($current -match 'F33E0C8E001') {
        return New-Object PSObject -Property @{ Available = $true; Summary = 'Feature_AllKeysAndBootMgrByWinCS disabled (F33E0C8E001, default)' }
    }
    $short = ($text -replace '\s+', ' ').Trim()
    if ($short.Length -gt 90) { $short = $short.Substring(0, 87) + '...' }
    return New-Object PSObject -Property @{ Available = $true; Summary = ('present (' + $short + ')') }
}

function Get-SbFirmwareInfo {
    # OEM firmware version and date: Win32_BIOS, then HARDWARE\DESCRIPTION\System\BIOS.
    $ver = ''
    $date = ''
    try {
        $bios = @(Get-CimInstance -ClassName 'Win32_BIOS' -ErrorAction Stop) | Select-Object -First 1
        if ($null -ne $bios) {
            $ver = [string](Get-ToolkitSafeProperty -InputObject $bios -PropertyName 'SMBIOSBIOSVersion' -DefaultValue '')
            $rd = Get-ToolkitSafeProperty -InputObject $bios -PropertyName 'ReleaseDate' -DefaultValue $null
            if ($null -ne $rd) { try { $date = ([datetime]$rd).ToString('yyyy-MM-dd') } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-SbFirmwareInfo: ' + $_.Exception.Message) } } }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-SbFirmwareInfo: ' + $_.Exception.Message) } }
    if ([string]::IsNullOrEmpty($ver)) {
        $ver  = [string](Get-ToolkitRegValue -Path 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -Name 'BIOSVersion')
        $date = [string](Get-ToolkitRegValue -Path 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -Name 'BIOSReleaseDate')
    }
    return New-Object PSObject -Property @{ Version = $ver; Date = $date }
}

function Write-SbBanner {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Title,
        [Parameter(Mandatory = $true)]
        $OsInfo
    )
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host (' ' + $Title + ' v' + $env:TOOL_VERSION) -ForegroundColor Cyan
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ('  OS / Build : ' + $OsInfo.ProductName + ' ' + $OsInfo.Version + ' (build ' + $OsInfo.FullBuild + ', ' + $OsInfo.Arch + ')') -ForegroundColor Gray
    Write-Host ('  PowerShell : ' + $PSVersionTable.PSVersion.ToString() + ' | Console: ' + $(if ($env:WT_SESSION) { 'Windows Terminal' } else { 'Console Host' })) -ForegroundColor DarkGray
    if (-not [string]::IsNullOrWhiteSpace($env:LOG_FILE)) {
        Write-Host ('  Log file   : ' + $env:LOG_FILE) -ForegroundColor DarkGray
    }
    Write-Host ''
}
