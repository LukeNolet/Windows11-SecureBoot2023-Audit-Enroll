# ============================================================================
# Component : LegacyBios-Readiness
# Version   : 4.1.0
# Requires  : Windows PowerShell 5.1, Set-StrictMode 2.0 safe
# Depends on: SecureBoot-Common.ps1, components/shared/Toolkit-SafeHelpers.ps1,
#             Toolkit-Activity.ps1 (Invoke-ToolkitProcessWithActivity)
# Purpose   : Read-only check for PCs that boot in Legacy BIOS (CSM) mode.
#             Secure Boot needs UEFI boot, and UEFI boot needs a GPT system
#             disk. This checks the firmware boot mode, Windows version, system
#             disk layout, runs "mbr2gpt /validate /allowFullOS" (validation
#             only, no conversion) and BitLocker, then lists the steps.
#             Nothing here changes the disk, the firmware or BitLocker.
# Docs      : learn.microsoft.com/windows/deployment/mbr-to-gpt
# Exit codes: 0 ready to convert, or already UEFI
#             1 error while checking
#             2 blocker found (mbr2gpt validation failed or not available)
# ============================================================================
Set-StrictMode -Version 2.0

# MBR2GPT ships with Windows 10 1703 (build 15063) and later.
$script:LbMbr2GptMinBuild = 15063

function Get-LbSystemDiskInfo {
    # System disk = disk that holds the Windows partition. MBR type 5 and 15
    # are extended partitions, which mbr2gpt cannot convert.
    $letter = ([string]$env:SystemDrive).TrimEnd(':')
    $part = Get-Partition -DriveLetter $letter -ErrorAction Stop
    $disk = Get-Disk -Number $part.DiskNumber -ErrorAction Stop
    $parts = @(Get-Partition -DiskNumber $part.DiskNumber -ErrorAction Stop)
    $extended = 0
    $primary = 0
    foreach ($p in $parts) {
        $mbrType = Get-ToolkitSafeProperty -InputObject $p -PropertyName 'MbrType'
        $type = [string](Get-ToolkitSafeProperty -InputObject $p -PropertyName 'Type' -DefaultValue '')
        if ($type -match 'Extended|Logical' -or ($null -ne $mbrType -and ([int]$mbrType -eq 5 -or [int]$mbrType -eq 15))) { $extended++ } else { $primary++ }
    }
    # PartitionStyle is shown as text (MBR / GPT / RAW); the raw CIM value is 1 / 2 / 0.
    $style = [string]$disk.PartitionStyle
    switch ($style) { '0' { $style = 'RAW' } '1' { $style = 'MBR' } '2' { $style = 'GPT' } }
    return New-Object PSObject -Property @{
        DiskNumber     = [int]$part.DiskNumber
        PartitionStyle = $style
        FriendlyName   = [string]$disk.FriendlyName
        SizeGB         = [Math]::Round(([double]$disk.Size / 1GB), 1)
        PartitionCount = $parts.Count
        PrimaryCount   = $primary
        ExtendedCount  = $extended
    }
}

function Get-LbMbr2GptResultText {
    param([int]$Code)
    switch ($Code) {
        0 { return 'validation passed' }
        1 { return 'canceled by the user' }
        2 { return 'internal error' }
        3 { return 'initialization error' }
        4 { return 'invalid command-line parameters' }
        5 { return 'error reading the geometry and layout of the disk' }
        6 { return 'one or more volumes on the disk is encrypted' }
        7 { return 'the disk geometry and layout do not meet the requirements' }
        default { return ('return code ' + $Code) }
    }
}

function Invoke-LbMbr2GptValidate {
    param([int]$DiskNumber)
    $exe = Join-Path $env:SystemRoot 'System32\mbr2gpt.exe'
    if (-not (Test-Path -LiteralPath $exe)) {
        return New-Object PSObject -Property @{ Ran = $false; ExitCode = -1; LogDir = ''; Detail = 'mbr2gpt.exe not found in System32' }
    }
    # /logs: the directory must already exist (it is not created by mbr2gpt).
    $base = Split-Path -Parent ([string]$env:LOG_FILE)
    if ([string]::IsNullOrWhiteSpace($base)) { $base = Join-Path $env:TEMP 'SecureBoot2023-Logs' }
    $logDir = Join-Path $base ('mbr2gpt-' + (Get-Date).ToString('yyyyMMdd-HHmmss'))
    try { New-Item -ItemType Directory -Path $logDir -Force -ErrorAction Stop | Out-Null } catch { $logDir = '' }
    $argList = @('/validate', ('/disk:' + $DiskNumber), '/allowFullOS')
    if ($logDir) { $argList += ('/logs:"' + $logDir + '"') }
    $r = Invoke-ToolkitProcessWithActivity -FilePath $exe -ArgumentList ($argList -join ' ') -Label 'mbr2gpt /validate (read-only)'
    return New-Object PSObject -Property @{ Ran = $true; ExitCode = [int]$r.ExitCode; LogDir = $logDir; Detail = (Get-LbMbr2GptResultText -Code ([int]$r.ExitCode)) }
}

function Write-LbSteps {
    param(
        [bool]$NeedsConvert,
        [bool]$BitLockerOn
    )
    Write-Host ''
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Cyan
    Write-Host ' STEPS TO SWITCH THIS PC TO UEFI AND SECURE BOOT (do them yourself, in order)' -ForegroundColor Cyan
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Cyan
    $n = 1
    Write-Host (' ' + $n + '. Back up your files, or take a full disk image.') -ForegroundColor White; $n++
    Write-Host ('    Check the PC firmware setup has a UEFI boot option (often "Boot mode" or "CSM").') -ForegroundColor Gray
    if ($BitLockerOn) {
        Write-Host (' ' + $n + '. Save the BitLocker recovery key, then suspend BitLocker:') -ForegroundColor White; $n++
        Write-Host ('      manage-bde -protectors -disable ' + $env:SystemDrive) -ForegroundColor Cyan
    }
    if ($NeedsConvert) {
        Write-Host (' ' + $n + '. Convert the system disk to GPT from an elevated Command Prompt:') -ForegroundColor White; $n++
        Write-Host '      mbr2gpt /convert /allowFullOS' -ForegroundColor Cyan
        Write-Host '    This cannot be undone. After it, the disk only boots in UEFI mode.' -ForegroundColor Yellow
    }
    Write-Host (' ' + $n + '. Restart into firmware setup, set the boot mode to UEFI and turn CSM off.') -ForegroundColor White; $n++
    Write-Host (' ' + $n + '. Turn Secure Boot on in firmware setup (restore factory keys if offered), save and exit.') -ForegroundColor White; $n++
    if ($BitLockerOn) {
        Write-Host (' ' + $n + '. In Windows, delete and recreate the BitLocker protectors, as Microsoft') -ForegroundColor White; $n++
        Write-Host '    documents for disks converted with mbr2gpt, then resume BitLocker.' -ForegroundColor White
    }
    Write-Host (' ' + $n + '. Run ..\' + $script:SbCheckScript + ' (or the -Compat version on Windows 10)') -ForegroundColor White
    Write-Host '    to check the Secure Boot 2023 certificates.' -ForegroundColor White
}

function Invoke-LegacyBiosReadiness {
    $os = Get-SbOsInfo
    Write-SbBanner -Title 'Legacy BIOS to UEFI Readiness Check (read-only)' -OsInfo $os

    # [1/4] Firmware boot mode
    Set-ToolkitActivityStep -Step 1 -Label 'Firmware boot mode' -Percent 10
    $peFw = Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control' -Name 'PEFirmwareType'
    if ($null -ne $peFw -and [int]$peFw -eq 2) {
        Write-Host '[1/4] Boot mode           : UEFI. This PC does not need this check.' -ForegroundColor Green
        $chk = if ([int]$os.BuildNumber -ge $script:SbMainMinBuild) { 'Check-SecureBoot2023.cmd' } else { 'Check-SecureBoot2023-Compat.cmd' }
        Write-Host ('      Run ..\' + $chk + ' to check Secure Boot and the 2023 certificates.') -ForegroundColor Cyan
        $script:ExitCode = 0
        return
    }
    if ($null -eq $peFw) {
        Write-Host '[1/4] Boot mode           : unknown (PEFirmwareType not readable)' -ForegroundColor Yellow
    } else {
        Write-Host '[1/4] Boot mode           : Legacy BIOS (CSM). Secure Boot is not available.' -ForegroundColor Yellow
    }

    # [2/4] Windows version
    Set-ToolkitActivityStep -Step 2 -Label 'Windows version' -Percent 25
    if ([int]$os.BuildNumber -lt $script:LbMbr2GptMinBuild) {
        Write-Host ('[2/4] Windows version     : build ' + $os.FullBuild + ' is older than Windows 10 1703. mbr2gpt is not included.') -ForegroundColor Red
        Write-Host '      Update Windows first. Microsoft does not support converting Windows 7 or 8.x system disks.' -ForegroundColor Yellow
        $script:ExitCode = 2
        return
    }
    Write-Host ('[2/4] Windows version     : ' + $os.ProductName + ' ' + $os.Version + ' (build ' + $os.FullBuild + '), mbr2gpt available') -ForegroundColor Green

    # [3/4] System disk and mbr2gpt validation
    Set-ToolkitActivityStep -Step 3 -Label 'System disk layout and mbr2gpt validation' -Percent 40
    $disk = Get-LbSystemDiskInfo
    Write-Host ('[3/4] System disk         : disk ' + $disk.DiskNumber + ', ' + $disk.FriendlyName + ', ' + $disk.SizeGB + ' GB, ' + $disk.PartitionStyle + ', ' + $disk.PartitionCount + ' partitions')
    $needsConvert = ($disk.PartitionStyle -eq 'MBR')
    $blocker = $false
    if ($disk.PartitionStyle -eq 'GPT') {
        Write-Host '      The disk is already GPT. Only the firmware boot mode needs to change.' -ForegroundColor Green
    } elseif ($needsConvert) {
        if ($disk.ExtendedCount -gt 0) {
            Write-Host '      Extended / logical partitions found. mbr2gpt cannot convert this disk.' -ForegroundColor Red
            $blocker = $true
        }
        if ($disk.PrimaryCount -gt 3) {
            Write-Host ('      ' + $disk.PrimaryCount + ' primary partitions. mbr2gpt allows at most 3.') -ForegroundColor Red
            $blocker = $true
        }
        $v = Invoke-LbMbr2GptValidate -DiskNumber $disk.DiskNumber
        if (-not $v.Ran) {
            Write-Host ('      mbr2gpt validation : not run (' + $v.Detail + ')') -ForegroundColor Red
            $blocker = $true
        } elseif ($v.ExitCode -eq 0) {
            Write-Host '      mbr2gpt validation : PASSED (no changes made)' -ForegroundColor Green
        } else {
            Write-Host ('      mbr2gpt validation : FAILED, ' + $v.Detail) -ForegroundColor Red
            $blocker = $true
        }
        if ($v.LogDir) {
            Write-Host ('      mbr2gpt logs       : ' + $v.LogDir + ' (setupact.log and setuperr.log have the details)') -ForegroundColor DarkGray
        }
    } else {
        Write-Host ('      Partition style "' + $disk.PartitionStyle + '" is not MBR or GPT.') -ForegroundColor Red
        $blocker = $true
    }

    # [4/4] BitLocker
    Set-ToolkitActivityStep -Step 4 -Label 'BitLocker' -Percent 85
    $bl = Get-SbBitLockerStatus -Drive $env:SystemDrive
    Write-Host ('[4/4] BitLocker (' + $env:SystemDrive + ')    : ' + $bl.Detail) -ForegroundColor $(if ($bl.Active) { 'Yellow' } else { 'Green' })

    Write-LbSteps -NeedsConvert $needsConvert -BitLockerOn ([bool]$bl.Active)
    Write-Host ''
    if ($blocker) {
        Write-Host ' RESULT: NOT READY. Fix the items in red, then run this check again.' -ForegroundColor Red
        Set-ToolkitTaskbarProgress -State 2 -Percent 100
        $script:ExitCode = 2
    } else {
        Write-Host ' RESULT: READY. Follow the steps above. This check changed nothing.' -ForegroundColor Green
        $script:ExitCode = 0
    }
}
