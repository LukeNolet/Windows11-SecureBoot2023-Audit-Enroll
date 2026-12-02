# ============================================================================
# File      : tests/SecureBoot.Tests.ps1
# Requires  : Pester 5.3+, Windows PowerShell 5.1 or PowerShell 7.x
# Purpose   : Unit tests for components\*.ps1 of the Secure Boot 2023 tools.
#             Firmware, registry, BitLocker, events and disks are all mocked: the
#             tests never read or change Secure Boot, BitLocker or a disk.
# Run       : tests\Invoke-PesterTests.ps1
# ============================================================================

BeforeAll {
    $root = Split-Path -Parent $PSScriptRoot
    $comp = Join-Path $root 'components'
    . (Join-Path $comp 'shared/Toolkit-SafeHelpers.ps1')
    foreach ($f in @('SecureBoot-Common.ps1', 'SecureBoot-Audit.ps1', 'SecureBoot-Enroll.ps1', 'LegacyBios-Readiness.ps1')) {
        . (Join-Path $comp $f)
    }
    # Stubs for shared console helpers and for cmdlets that do not exist on every runner
    function Write-ToolkitActivityStatus { param($Percent) }
    function Set-ToolkitTaskbarProgress { param($State, $Percent) }
    function Set-ToolkitActivityWaiting { param($Waiting) }
    function Get-CimInstance { param($ClassName, $Namespace, $Filter, $ErrorAction) }
    function Get-SecureBootUEFI { param($Name, $ErrorAction) }
    function Confirm-SecureBootUEFI { param($ErrorAction) }
    function Get-Partition { param($DriveLetter, $DiskNumber, $ErrorAction) }
    function Get-ToolkitBitLockerState { param($MountPoint) }
    function Read-ToolkitTypedConfirmation { param($Word, $Prompt, $Details) return $false }
    function Start-ScheduledTask { param($TaskPath, $TaskName, $ErrorAction) }
    function Get-WinEvent { param($FilterHashtable, $MaxEvents, $ErrorAction) }
    function New-SbVar([string[]]$Names) {
        $text = 'header ' + ($Names -join ' padding ') + ' trailer'
        return [pscustomobject]@{ Bytes = [System.Text.Encoding]::ASCII.GetBytes($text) }
    }
}

Describe 'AvailableUpdates helpers' {
    It 'names every bit of the recommended 0x5944 mask and no revocation bit' {
        $t = Format-SbAvailableUpdatesFlags -Mask 0x5944
        foreach ($bit in @('0x0004', '0x0040', '0x0100', '0x0800', '0x1000', '0x4000')) { $t | Should -Match $bit }
        foreach ($bit in @('0x0002', '0x0080', '0x0200', '0x0400')) { $t | Should -Not -Match $bit }
    }
    It 'shows None for 0' { Format-SbAvailableUpdatesFlags -Mask 0 | Should -Be 'None' }
    It 'converts a negative DWORD read from the registry to its unsigned value' {
        ConvertTo-SbUInt32Safe -Value -1 | Should -Be ([uint32]4294967295)
        ConvertTo-SbUInt32Safe -Value 0x5944 | Should -Be ([uint32]0x5944)
        ConvertTo-SbUInt32Safe -Value $null | Should -BeNullOrEmpty
    }
}

Describe 'Test-SbTrackMatchesOs' {
    It 'Track <Track> on build <Build> fits = <Fits>' -TestCases @(
        @{ Track = 'Main'; Build = 26200; Fits = $true }
        @{ Track = 'Main'; Build = 26100; Fits = $false }
        @{ Track = 'Compat'; Build = 19045; Fits = $true }
        @{ Track = 'Compat'; Build = 26200; Fits = $false }
        @{ Track = 'Compat'; Build = 9600; Fits = $false }
    ) {
        $script:ExitCode = 0
        Initialize-SbTrack -Track $Track
        $os = [pscustomobject]@{ BuildNumber = $Build; FullBuild = [string]$Build; ProductName = 'Windows'; Version = 'x' }
        Test-SbTrackMatchesOs -OsInfo $os -Kind 'Check' | Should -Be $Fits
        if (-not $Fits) { $script:ExitCode | Should -Be 11 }
    }
}

Describe 'Get-SbStateSafe' {
    It 'reports Legacy BIOS from PEFirmwareType 1 even if the SecureBoot State key exists' {
        Mock Get-ToolkitRegValue { 1 } -ParameterFilter { $Name -eq 'PEFirmwareType' }
        Mock Get-ToolkitRegValue { 0 } -ParameterFilter { $Name -eq 'UEFISecureBootEnabled' }
        (Get-SbStateSafe).Supported | Should -BeFalse
    }
    It 'uses Confirm-SecureBootUEFI on UEFI' {
        Mock Get-ToolkitRegValue { 2 } -ParameterFilter { $Name -eq 'PEFirmwareType' }
        Mock Confirm-SecureBootUEFI { $true }
        $s = Get-SbStateSafe
        $s.Supported | Should -BeTrue
        $s.Enabled | Should -BeTrue
    }
    It 'falls back to UEFISecureBootEnabled when the cmdlet fails' {
        Mock Get-ToolkitRegValue { 2 } -ParameterFilter { $Name -eq 'PEFirmwareType' }
        Mock Get-ToolkitRegValue { 0 } -ParameterFilter { $Name -eq 'UEFISecureBootEnabled' }
        Mock Confirm-SecureBootUEFI { throw 'not supported' }
        $s = Get-SbStateSafe
        $s.Supported | Should -BeTrue
        $s.Enabled | Should -BeFalse
    }
}

Describe 'Get-SbUefiCertInventory' {
    It 'finds the 2023 certificates and sees no third-party gap' {
        Mock Get-SecureBootUEFI { New-SbVar @('Microsoft Windows Production PCA 2011', 'Windows UEFI CA 2023', 'Microsoft Corporation UEFI CA 2011', 'Microsoft UEFI CA 2023', 'Microsoft Option ROM UEFI CA 2023') } -ParameterFilter { $Name -eq 'db' }
        Mock Get-SecureBootUEFI { New-SbVar @('Microsoft Corporation KEK CA 2011', 'Microsoft Corporation KEK 2K CA 2023') } -ParameterFilter { $Name -eq 'KEK' }
        $c = Get-SbUefiCertInventory
        $c.Has2023 | Should -BeTrue
        $c.Kek2023 | Should -BeTrue
        $c.Needs3p2023 | Should -BeFalse
    }
    It 'needs the third-party 2023 CAs when only the 2011 third-party CA is present' {
        Mock Get-SecureBootUEFI { New-SbVar @('Microsoft Windows Production PCA 2011', 'Microsoft Corporation UEFI CA 2011') } -ParameterFilter { $Name -eq 'db' }
        Mock Get-SecureBootUEFI { New-SbVar @('Microsoft Corporation KEK CA 2011') } -ParameterFilter { $Name -eq 'KEK' }
        $c = Get-SbUefiCertInventory
        $c.Has2023 | Should -BeFalse
        $c.Has3p2023 | Should -BeFalse
        $c.Needs3p2023 | Should -BeTrue
        $c.Kek2023 | Should -BeFalse
    }
    It 'does not read "Microsoft Option ROM UEFI CA 2023" as "Microsoft UEFI CA 2023"' {
        Mock Get-SecureBootUEFI { New-SbVar @('Microsoft Corporation UEFI CA 2011', 'Microsoft Option ROM UEFI CA 2023') } -ParameterFilter { $Name -eq 'db' }
        Mock Get-SecureBootUEFI { $null } -ParameterFilter { $Name -eq 'KEK' }
        $c = Get-SbUefiCertInventory
        $c.HasOptRom2023 | Should -BeTrue
        $c.Has3p2023 | Should -BeFalse
        $c.KekQueried | Should -BeFalse
    }
    It 'reports a db read error' {
        Mock Get-SecureBootUEFI { throw 'privilege not held' } -ParameterFilter { $Name -eq 'db' }
        (Get-SbUefiCertInventory).DbError | Should -Match 'privilege'
    }
}

Describe 'Get-SbRebootEventStartTime (event 1800 only counts after the last start)' {
    It 'uses the last start when it is within 14 days' {
        $boot = (Get-Date).AddHours(-3)
        Mock Get-CimInstance { [pscustomobject]@{ LastBootUpTime = $boot } }
        (Get-SbRebootEventStartTime) | Should -Be $boot
    }
    It 'uses 14 days ago when the last start is older' {
        Mock Get-CimInstance { [pscustomobject]@{ LastBootUpTime = (Get-Date).AddDays(-40) } }
        $t = Get-SbRebootEventStartTime
        ((Get-Date) - $t).TotalDays | Should -BeGreaterThan 13.9
        ((Get-Date) - $t).TotalDays | Should -BeLessThan 14.1
    }
    It 'uses 14 days ago when the start time cannot be read' {
        Mock Get-CimInstance { throw 'WMI broken' }
        ((Get-Date) - (Get-SbRebootEventStartTime)).TotalDays | Should -BeGreaterThan 13.9
    }
}

Describe 'Get-SbBitLockerStatus' {
    It 'maps <Prot> to state <State>' -TestCases @(
        @{ Prot = 'On'; On = $true; State = 'On' }
        @{ Prot = 'Off'; On = $false; State = 'OffOrSuspended' }
        @{ Prot = 'Suspended'; On = $false; State = 'OffOrSuspended' }
        @{ Prot = 'Unknown'; On = $null; State = 'Unknown' }
    ) {
        Mock Get-ToolkitBitLockerState { [pscustomobject]@{ Found = $true; ProtectionOn = $On; Protection = $Prot; ConversionStatus = 'FullyEncrypted'; Source = 'Test'; Error = ''; HasRecoveryPassword = $true; RequiresBootInput = $false } }
        (Get-SbBitLockerStatus -Drive 'C:').State | Should -Be $State
    }
}

Describe 'Invoke-SbBitLockerSafetyGate' {
    BeforeEach {
        $script:ExitCode = 0
        Mock Get-SbBitLockerStatus { [pscustomobject]@{ Active = $true; State = 'On'; Detail = 'On'; HasRecoveryPassword = $true; RequiresBootInput = $false; Source = 'Test' } }
        Mock Read-SbYesNoPrompt { $true }
    }
    It 'plans a 2-restart suspension for choice 1' {
        Mock Read-SbInput { '1' }
        $p = Invoke-SbBitLockerSafetyGate
        $p.Passed | Should -BeTrue
        $p.RebootCount | Should -Be 2
        $p.NeedsSuspend | Should -BeTrue
    }
    It 'plans an indefinite suspension (-rc 0) for choice 2' {
        Mock Read-SbInput { '2' }
        (Invoke-SbBitLockerSafetyGate).RebootCount | Should -Be 0
    }
    It 'cancels with exit 6 for Q (nothing changed)' {
        Mock Read-SbInput { 'Q' }
        (Invoke-SbBitLockerSafetyGate).Passed | Should -BeFalse
        $script:ExitCode | Should -Be 6
    }
    It 'stops with exit 2 when the recovery key backup is not confirmed' {
        Mock Read-SbYesNoPrompt { $false }
        (Invoke-SbBitLockerSafetyGate).Passed | Should -BeFalse
        $script:ExitCode | Should -Be 2
    }
    It 'needs CONTINUE when the BitLocker state is unknown' {
        Mock Get-SbBitLockerStatus { [pscustomobject]@{ Active = $false; State = 'Unknown'; Detail = '?'; HasRecoveryPassword = $null; RequiresBootInput = $false; Source = '' } }
        Mock Read-ToolkitTypedConfirmation { $false }
        (Invoke-SbBitLockerSafetyGate).Passed | Should -BeFalse
        $script:ExitCode | Should -Be 2
        Should -Invoke Read-ToolkitTypedConfirmation -ParameterFilter { $Word -eq 'CONTINUE' }
    }
}

Describe 'Confirm-SbEnrollment' {
    BeforeEach { $script:ExitCode = 0 }
    It 'asks for APPLY, then SUSPEND when BitLocker must be suspended' {
        Mock Read-ToolkitTypedConfirmation { $true }
        Confirm-SbEnrollment -Mode ([pscustomobject]@{ Mask = [uint32]0x5944 }) -BitLockerPlan ([pscustomobject]@{ NeedsSuspend = $true; RebootCount = 2 }) | Should -BeTrue
        Should -Invoke Read-ToolkitTypedConfirmation -Times 1 -Exactly -ParameterFilter { $Word -eq 'APPLY' }
        Should -Invoke Read-ToolkitTypedConfirmation -Times 1 -Exactly -ParameterFilter { $Word -eq 'SUSPEND' }
    }
    It 'cancels with exit 6 when SUSPEND is not typed' {
        Mock Read-ToolkitTypedConfirmation { $true } -ParameterFilter { $Word -eq 'APPLY' }
        Mock Read-ToolkitTypedConfirmation { $false } -ParameterFilter { $Word -eq 'SUSPEND' }
        Confirm-SbEnrollment -Mode ([pscustomobject]@{ Mask = [uint32]0x40 }) -BitLockerPlan ([pscustomobject]@{ NeedsSuspend = $true; RebootCount = 0 }) | Should -BeFalse
        $script:ExitCode | Should -Be 6
    }
}

Describe 'Invoke-SbAvailableUpdatesStaging' {
    BeforeEach {
        $script:ExitCode = 0
        Mock Test-Path { $true } -ParameterFilter { $LiteralPath -like 'HKLM:*' }
        Mock Get-ToolkitRegValue { $null }
        Mock Resume-SbBitLocker { $true }
        Mock Start-ScheduledTask { }
        Mock Start-Sleep { }
        Mock Get-WinEvent { }
    }
    It 'merges the mask into AvailableUpdates (keeping existing bits) and starts the task' {
        Mock Get-ToolkitRegValue { 0x4000 } -ParameterFilter { $Name -eq 'AvailableUpdates' }
        Mock New-ItemProperty { }
        Invoke-SbAvailableUpdatesStaging -TargetMask 0x0040 -SuspendMode 'NotNeeded'
        $script:ExitCode | Should -Be 0
        Should -Invoke New-ItemProperty -Times 1 -Exactly -ParameterFilter { $Name -eq 'AvailableUpdates' -and $Value -eq 0x4040 }
        Should -Invoke Start-ScheduledTask -Times 1 -Exactly
    }
    It 'turns BitLocker back on when the registry write fails after this run suspended it (exit 7)' {
        Mock New-ItemProperty { throw 'Access is denied' }
        Invoke-SbAvailableUpdatesStaging -TargetMask 0x5944 -SuspendMode 'Indefinite' -SuspendedByThisRun $true
        $script:ExitCode | Should -Be 7
        Should -Invoke Resume-SbBitLocker -Times 1 -Exactly
        Should -Invoke Start-ScheduledTask -Times 0 -Exactly
    }
    It 'leaves BitLocker alone on a failed write when this run did not suspend it' {
        Mock New-ItemProperty { throw 'Access is denied' }
        Invoke-SbAvailableUpdatesStaging -TargetMask 0x5944 -SuspendMode 'NotNeeded'
        $script:ExitCode | Should -Be 7
        Should -Invoke Resume-SbBitLocker -Times 0 -Exactly
    }
}

Describe 'Legacy BIOS readiness helpers' {
    It 'names every documented mbr2gpt return code' {
        foreach ($c in @(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 100)) { Get-SbLegacyMbr2GptResultText -Code $c | Should -Not -Match '^return code' }
        Get-SbLegacyMbr2GptResultText -Code 6 | Should -Match 'encrypted'
        Get-SbLegacyMbr2GptResultText -Code 42 | Should -Be 'return code 42'
    }
    It 'uses the disk with the system partition, which mbr2gpt converts' {
        Mock Get-Partition { @(
            [pscustomobject]@{ DiskNumber = 0; IsSystem = $true; IsActive = $true }
            [pscustomobject]@{ DiskNumber = 1; IsSystem = $false; IsActive = $false }
        ) }
        Get-SbLegacySystemDiskNumber -WindowsDiskNumber 1 | Should -Be 0
    }
    It 'keeps the Windows disk when it holds the system partition' {
        Mock Get-Partition { @(
            [pscustomobject]@{ DiskNumber = 2; IsSystem = $false; IsActive = $true }
            [pscustomobject]@{ DiskNumber = 0; IsSystem = $true; IsActive = $true }
        ) }
        Get-SbLegacySystemDiskNumber -WindowsDiskNumber 0 | Should -Be 0
    }
    It 'falls back to the Windows disk when no system partition is reported' {
        Mock Get-Partition { @([pscustomobject]@{ DiskNumber = 3; IsSystem = $false; IsActive = $false }) }
        Get-SbLegacySystemDiskNumber -WindowsDiskNumber 3 | Should -Be 3
        Mock Get-Partition { throw 'Storage module missing' }
        Get-SbLegacySystemDiskNumber -WindowsDiskNumber 3 | Should -Be 3
    }
}
