# ============================================================================
# Component : SecureBoot-Common
# Version   : 4.0.0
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

function Get-SecureBootErrorDescription {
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
        IsWin11     = ($buildNum -ge 22000)
    }
}

function Get-SecureBootStateSafe {
    # Firmware type first: HKLM\SYSTEM\CurrentControlSet\Control\PEFirmwareType is 1 for
    # Legacy BIOS and 2 for UEFI. On Legacy BIOS the SecureBoot\State key can still exist
    # with UEFISecureBootEnabled = 0, so it must not be read as "UEFI, Secure Boot off".
    $peFw = Get-RegValueSafe -Path 'HKLM:\SYSTEM\CurrentControlSet\Control' -Name 'PEFirmwareType'
    if ($null -ne $peFw -and [int]$peFw -eq 1) {
        return New-Object PSObject -Property @{ Supported = $false; Enabled = $false; Source = 'PEFirmwareType=1 (Legacy BIOS)' }
    }

    # Layer 1: SecureBoot PowerShell module
    try {
        $enabled = Confirm-SecureBootUEFI -ErrorAction Stop
        return New-Object PSObject -Property @{ Supported = $true; Enabled = [bool]$enabled; Source = 'Confirm-SecureBootUEFI' }
    } catch { }

    # Layer 2: SecureBoot\State registry value, then PEFirmwareType = 2 (UEFI)
    $sbRegVal = Get-RegValueSafe -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -Name 'UEFISecureBootEnabled'
    if ($null -ne $sbRegVal) {
        return New-Object PSObject -Property @{ Supported = $true; Enabled = ([int]$sbRegVal -eq 1); Source = 'Registry UEFISecureBootEnabled' }
    }
    if ($null -ne $peFw -and [int]$peFw -eq 2) {
        return New-Object PSObject -Property @{ Supported = $true; Enabled = $false; Source = 'PEFirmwareType=2 (UEFI)' }
    }
    return New-Object PSObject -Property @{ Supported = $false; Enabled = $false; Source = 'Not UEFI or not detectable' }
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
            $q = Invoke-ToolkitNativeCommand -FilePath $schExe -Arguments @('/query', '/tn', '\Microsoft\Windows\PI\Secure-Boot-Update', '/fo', 'LIST')
            $out = (@($q.Output) -join "`n")
            if ($q.ExitCode -eq 0) {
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
        $bde = (@((Invoke-ToolkitNativeCommand -FilePath $bdeExe -Arguments @('-status', $Drive)).Output) -join "`n")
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

function Get-SbBitLockerStatus {
    param([string]$Drive)
    $res = Get-BitLockerStatusFromModule -Drive $Drive
    if ($null -ne $res) { return $res }

    $res = Get-BitLockerStatusFromCim -Drive $Drive
    if ($null -ne $res) { return $res }

    $res = Get-BitLockerStatusFromManageBde -Drive $Drive
    if ($null -ne $res) { return $res }

    return (New-BitLockerResult -Active $false -State 'Unknown' -Detail 'Unable to query encryption state' -HasRecoveryPassword $null -Source 'None')
}

function Get-UefiCertInventory {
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
    } catch { }

    return $inv
}


function Get-WinCsSecureBootStatus {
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
            if ($null -ne $rd) { try { $date = ([datetime]$rd).ToString('yyyy-MM-dd') } catch { } }
        }
    } catch { }
    if ([string]::IsNullOrEmpty($ver)) {
        $ver  = [string](Get-RegValueSafe -Path 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -Name 'BIOSVersion')
        $date = [string](Get-RegValueSafe -Path 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -Name 'BIOSReleaseDate')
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
