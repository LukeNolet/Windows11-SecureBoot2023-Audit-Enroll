# ============================================================================
# Component : SecureBoot-Enroll
# Version   : 4.4.0
# Requires  : Windows PowerShell 5.1, Set-StrictMode 2.0 safe
# Depends on: SecureBoot-Common.ps1, components/shared/Toolkit-SafeHelpers.ps1,
#             Toolkit-Confirm.ps1 (Read-ToolkitTypedConfirmation: APPLY for the
#             registry and task, SUSPEND for BitLocker, CONTINUE to go on
#             despite a battery, unknown power or unknown BitLocker warning),
#             Toolkit-PendingReboot.ps1, Toolkit-PowerSource.ps1
# Purpose   : Guided Secure Boot 2023 certificate enrollment. Read-only gates
#             run first (UEFI, Secure Boot, SetupMode, task and payload,
#             pending restart, firmware age, power, BitLocker plan). Nothing is
#             changed until the operator types APPLY (and SUSPEND when
#             BitLocker is on). Then BitLocker is suspended if needed,
#             AvailableUpdates is staged and the Secure-Boot-Update task is
#             started.
# Docs      : support.microsoft.com "Registry key updates for Secure Boot:
#             Windows devices with IT-managed updates"; KB5016061 (events);
#             learn.microsoft.com Suspend-BitLocker / manage-bde -protectors.
# ============================================================================
Set-StrictMode -Version 2.0

function Read-SbInput {
    # Read-Host with the running indicator switched to "waiting for input".
    param([string]$Prompt)
    Set-ToolkitActivityWaiting -Waiting $true
    try { return (Read-Host -Prompt $Prompt) } finally { Set-ToolkitActivityWaiting -Waiting $false }
}

function Read-SbYesNoPrompt {
    param([string]$Prompt)
    while ($true) {
        $ans = Read-SbInput -Prompt ($Prompt + ' [Y/N]')
        if ($null -eq $ans) { return $false }
        $t = $ans.Trim().ToUpperInvariant()
        if ($t -eq 'Y' -or $t -eq 'YES') { return $true }
        if ($t -eq 'N' -or $t -eq 'NO')  { return $false }
        Write-Host '  Please enter Y or N.' -ForegroundColor Yellow
    }
}

function Suspend-SbBitLocker {
    param(
        [string]$Drive,
        [uint32]$RebootCount = 2
    )
    # Layer 1: Official BitLocker PowerShell cmdlet (-RebootCount 0..15)
    try {
        Import-Module BitLocker -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction Stop
        Suspend-BitLocker -MountPoint $Drive -RebootCount ([int]$RebootCount) -ErrorAction Stop | Out-Null
        return $true
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Suspend-SbBitLocker: ' + $_.Exception.Message) } }

    # Layer 2: Official CIM Win32_EncryptableVolume.DisableKeyProtectors(DisableCount = 0..15)
    try {
        $filter = "DriveLetter='" + $Drive.Replace("'", "''") + "'"
        $encVol = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -Filter $filter -ErrorAction Stop) | Select-Object -First 1
        if ($null -ne $encVol) {
            $res = Invoke-CimMethod -InputObject $encVol -MethodName 'DisableKeyProtectors' -Arguments @{ DisableCount = [uint32]$RebootCount } -ErrorAction Stop
            if ($null -ne $res -and $res.ReturnValue -eq 0) { return $true }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Suspend-SbBitLocker: ' + $_.Exception.Message) } }

    # Layer 3: Native manage-bde CLI (-rc 0..15)
    try {
        $bdeExe = Join-Path ([Environment]::SystemDirectory) 'manage-bde.exe'
        if (Test-Path -LiteralPath $bdeExe) {
            $r = Invoke-ToolkitNativeCommand -FilePath $bdeExe -Arguments @('-protectors', '-disable', $Drive, '-rc', [string][int]$RebootCount)
            if ($r.ExitCode -eq 0) { return $true }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Suspend-SbBitLocker: ' + $_.Exception.Message) } }

    return $false
}

function Resume-SbBitLocker {
    # Turns BitLocker protection back on after this script suspended it, when the
    # Secure Boot staging that the suspension was for did not happen. Same three layers
    # as Suspend-SbBitLocker: Resume-BitLocker, Win32_EncryptableVolume.EnableKeyProtectors,
    # manage-bde -protectors -enable.
    param([string]$Drive)
    try {
        Import-Module BitLocker -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction Stop
        Resume-BitLocker -MountPoint $Drive -ErrorAction Stop | Out-Null
        return $true
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Resume-SbBitLocker: ' + $_.Exception.Message) } }
    try {
        $filter = "DriveLetter='" + $Drive.Replace("'", "''") + "'"
        $encVol = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -Filter $filter -ErrorAction Stop) | Select-Object -First 1
        if ($null -ne $encVol) {
            $res = Invoke-CimMethod -InputObject $encVol -MethodName 'EnableKeyProtectors' -ErrorAction Stop
            if ($null -ne $res -and $res.ReturnValue -eq 0) { return $true }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Resume-SbBitLocker: ' + $_.Exception.Message) } }
    try {
        $bdeExe = Join-Path ([Environment]::SystemDirectory) 'manage-bde.exe'
        if (Test-Path -LiteralPath $bdeExe) {
            $r = Invoke-ToolkitNativeCommand -FilePath $bdeExe -Arguments @('-protectors', '-enable', $Drive)
            if ($r.ExitCode -eq 0) { return $true }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Resume-SbBitLocker: ' + $_.Exception.Message) } }
    return $false
}

function Test-SbUefiAndComplianceGate {
    Set-SbProgress -State 1 -Percent 15
    Write-Host '[CHECK 1/7] Verifying UEFI Secure Boot state, SetupMode, and current certificates...'
    Import-Module SecureBoot -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction SilentlyContinue

    $sbInfo = Get-SbStateSafe
    if (-not $sbInfo.Supported) {
        Write-Host ('[BLOCKED] Secure Boot is not available: the PC boots in Legacy BIOS (CSM) mode (' + $sbInfo.Source + ').') -ForegroundColor Red
        Write-SbLegacyBiosRedirect
        return $null
    }
    if (-not $sbInfo.Enabled) {
        Write-Host '[BLOCKED] Secure Boot is currently DISABLED in UEFI firmware.' -ForegroundColor Red
        Write-Host '          Enable Secure Boot in UEFI/BIOS settings before proceeding.' -ForegroundColor Gray
        Set-SbProgress -State 2 -Percent 100
        $script:ExitCode = 4
        return $null
    }

    try {
        $setupModeVar = Get-SecureBootUEFI -Name SetupMode -ErrorAction Stop
        if ($null -ne $setupModeVar -and $null -ne $setupModeVar.Bytes -and $setupModeVar.Bytes.Length -gt 0 -and $setupModeVar.Bytes[0] -ne 0) {
            Write-Host '[BLOCKED] UEFI Secure Boot is in SetupMode (SetupMode = 1).' -ForegroundColor Red
            Write-Host '          Restore factory default Secure Boot keys in UEFI/BIOS settings so' -ForegroundColor Gray
            Write-Host '          SetupMode returns to 0 (User Mode) before enrolling Microsoft keys.' -ForegroundColor Gray
            Set-SbProgress -State 2 -Percent 100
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
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Test-SbUefiAndComplianceGate: ' + $_.Exception.Message) } }

    $sbPath      = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'
    $servPath    = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'
    $capable     = Get-ToolkitRegValue -Path $servPath -Name 'WindowsUEFICA2023Capable'
    $status      = Get-ToolkitRegValue -Path $servPath -Name 'UEFICA2023Status'
    $availCurU32 = ConvertTo-SbUInt32Safe -Value (Get-ToolkitRegValue -Path $sbPath -Name 'AvailableUpdates')
    $availPolU32 = ConvertTo-SbUInt32Safe -Value (Get-ToolkitRegValue -Path $servPath -Name 'AvailableUpdatesPolicy')
    $optOut      = Get-ToolkitRegValue -Path $sbPath -Name 'HighConfidenceOptOut'

    $needs3p2023    = $has3p2011 -and (-not $has3p2023 -or -not $hasOptRom2023)
    $bootMgrReady   = if ($null -ne $capable) { [int]$capable -ge 2 } else { ($status -eq 'Updated') }
    $fullyCompliant = $has2023 -and $kek2023 -and $bootMgrReady -and (-not $needs3p2023)

    if ($fullyCompliant) {
        Write-Host '[SKIP] Device ALREADY has Windows UEFI CA 2023, KEK 2K CA 2023, and the 2023 Boot Manager active.' -ForegroundColor Cyan
        Write-Host '       No changes needed (BitLocker was not modified). Exiting cleanly.' -ForegroundColor Gray
        Set-SbProgress -State 1 -Percent 100
        $script:ExitCode = 0
        return $null
    }

    Write-Host ('[PASS] Secure Boot ENABLED (User Mode). DB 2023: ' + $has2023 + ' | KEK 2023: ' + $kek2023 + ' | BootMgr Capable: ' + $(if ($null -ne $capable) { $capable } else { 'N/A' })) -ForegroundColor Green
    if ($null -ne $availCurU32 -and (($availCurU32 -band 0x1944) -ne 0)) {
        Write-Host ('[INFO] Pending additive flags already staged in AvailableUpdates: ' + ('0x{0:X4}' -f $availCurU32) + ' [' + (Format-SbAvailableUpdatesFlags -Mask $availCurU32) + ']') -ForegroundColor Cyan
    }
    if ($null -ne $availPolU32) {
        Write-Host ('[NOTE] Enterprise policy AvailableUpdatesPolicy is set (' + ('0x{0:X4}' -f $availPolU32) + '); GPO/MDM policy may govern AvailableUpdates on refresh.') -ForegroundColor Yellow
    }
    if ($optOut -eq 1) {
        Write-Host '[NOTE] HighConfidenceOptOut = 1 is set (automatic Windows Update rollout opted out; manual staging still works).' -ForegroundColor Yellow
    }
    return New-Object PSObject -Property @{ Has2023 = $has2023 }
}

function Test-SbTaskAndPayloadGate {
    Set-SbProgress -State 1 -Percent 28
    Write-Host '[CHECK 2/7] Verifying Secure-Boot-Update scheduled task and 2023 CA payloads...'

    $sbTaskInfo = Get-SbTaskSafe
    if (-not $sbTaskInfo.Exists) {
        Write-Host '[BLOCKED] Scheduled task \Microsoft\Windows\PI\Secure-Boot-Update is missing.' -ForegroundColor Red
        Write-Host '          Install current Windows Cumulative Updates (or Windows 10 ESU/LTSC updates), reboot, and retry.' -ForegroundColor Gray
        Set-SbProgress -State 2 -Percent 100
        $script:ExitCode = 9
        return $false
    }
    if ($sbTaskInfo.Disabled) {
        Write-Host '[BLOCKED] Scheduled task \Microsoft\Windows\PI\Secure-Boot-Update is DISABLED.' -ForegroundColor Red
        Write-Host '          Enable the scheduled task first, then re-run this script.' -ForegroundColor Gray
        Set-SbProgress -State 2 -Percent 100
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
        Set-SbProgress -State 2 -Percent 100
        $script:ExitCode = 9
        return $false
    }

    Write-Host ('[PASS] Task ready (' + $sbTaskInfo.State + '); ' + $allBins.Count + ' payload file(s) found (' + (($caBins | Select-Object -First 4 | ForEach-Object { $_.Name }) -join ', ') + ').') -ForegroundColor Green
    return $true
}

function Test-SbPendingRebootAndFirmwareGate {
    param([switch]$SkipPrompt)
    Set-SbProgress -State 1 -Percent 40
    Write-Host '[CHECK 3/7] Checking pending Windows reboots and firmware capsule state...'

    # Shared Toolkit-PendingReboot: CBS, Windows Update, pending.xml, computer rename and
    # (-IncludeFirmware) firmware devices with ConfigManagerErrorCode 14, read from the
    # 64-bit registry view. Pending file renames alone do not block.
    $pr = Get-ToolkitPendingReboot -IncludeFirmware
    $osReasons = @($pr.Reasons | Where-Object { [string]$_ -notlike 'Firmware device*' })
    if ($osReasons.Count -gt 0) {
        Write-Host '[BLOCKED] A Windows reboot is already pending from prior updates/drivers.' -ForegroundColor Red
        Write-Host ('          Reason: ' + ($osReasons -join '; ')) -ForegroundColor Gray
        Write-Host '          Reboot the device first so UEFI capsule/NVRAM queues are clear.' -ForegroundColor Gray
        Set-SbProgress -State 2 -Percent 100
        $script:ExitCode = 5
        return $false
    }

    if ($pr.FirmwarePending) {
        Write-Host '[BLOCKED] A UEFI/BIOS firmware device reports a pending restart (ConfigManagerErrorCode = 14).' -ForegroundColor Red
        Write-Host '          Complete the OEM firmware update and reboot FIRST, then re-run this script.' -ForegroundColor Gray
        Set-SbProgress -State 2 -Percent 100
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
    if ($SkipPrompt) { return $true }
    if (-not (Read-SbYesNoPrompt -Prompt 'Confirm NO OEM BIOS/UEFI firmware update is queued for the next reboot?')) {
        Write-Host '[ABORTED] Finish the OEM BIOS/UEFI firmware update and reboot first.' -ForegroundColor Yellow
        $script:ExitCode = 5
        return $false
    }
    return $true
}

function Select-SbDeploymentMode {
    param([bool]$Has2023)
    Set-SbProgress -State 1 -Percent 52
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
        $choice = Read-SbInput -Prompt 'Select deployment mode [1 / 2 / Q]'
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
                Set-SbProgress -State 1 -Percent 100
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

function Invoke-SbBitLockerSafetyGate {
    Set-SbProgress -State 1 -Percent 74
    Write-Host ''
    Write-Host ('[CHECK 6/7] Checking BitLocker / Device Encryption on ' + $env:SystemDrive + '...')
    $bl = Get-SbBitLockerStatus -Drive $env:SystemDrive

    if (-not $bl.Active -and $bl.State -ne 'Unknown') {
        Write-Host ('[PASS] BitLocker / Device Encryption is OFF or SUSPENDED (' + $bl.Detail + ').') -ForegroundColor Green
        return New-Object PSObject -Property @{ Passed = $true; SuspendMode = 'NotNeeded'; RebootCount = 0; NeedsSuspend = $false }
    }

    if ($bl.State -eq 'Unknown') {
        Write-Host ('[WARNING] Could not verify BitLocker / Device Encryption state (' + $bl.Detail + ').') -ForegroundColor Yellow
        # Standard word for going on despite a warning (shared Toolkit-Confirm)
        $ok = Read-ToolkitTypedConfirmation -Word 'CONTINUE' -Prompt 'BitLocker state is unknown. Continue anyway' -Details @(
            ('Check it first with: manage-bde -status ' + $env:SystemDrive),
            'Type CONTINUE only if BitLocker / Device Encryption is OFF or SUSPENDED and the Recovery Key is backed up.'
        )
        if (-not $ok) {
            Write-Host '[ABORTED] Verify BitLocker status manually before proceeding.' -ForegroundColor Yellow
            $script:ExitCode = 2
            return New-Object PSObject -Property @{ Passed = $false; SuspendMode = 'None' }
        }
        Write-Host '[CONFIRMED] Operator typed CONTINUE with an unknown BitLocker state.' -ForegroundColor Cyan
        return New-Object PSObject -Property @{ Passed = $true; SuspendMode = 'UnknownConfirmed'; RebootCount = 0; NeedsSuspend = $false }
    }

    Write-Host ''
    Write-Host ('[WARNING] BitLocker / Device Encryption is ACTIVE on ' + $env:SystemDrive + ' (' + $bl.Detail + ').') -ForegroundColor Yellow
    if ($bl.HasRecoveryPassword -eq $false) {
        Write-Host '[!] NO 48-digit Recovery Password protector was detected on this volume!' -ForegroundColor Red
    } elseif ($bl.HasRecoveryPassword -eq $true) {
        Write-Host '    Recovery Password protector is present on this volume.' -ForegroundColor Cyan
    }
    if ($bl.RequiresBootInput) {
        Write-Host '    A PIN, startup key or passphrase protector is set: someone must be at the PC' -ForegroundColor Yellow
        Write-Host '    to unlock it at each restart while the update finishes.' -ForegroundColor Yellow
    }
    Write-Host '    Modifying Secure Boot DB/KEK or Boot Manager alters TPM PCR[7] and will' -ForegroundColor White
    Write-Host '    trigger a BitLocker Recovery Key prompt on reboot unless suspended first.' -ForegroundColor White
    Write-Host ''
    if (-not (Read-SbYesNoPrompt -Prompt 'Confirm you have verified a backup of the BitLocker Recovery Key (Entra ID / AD / Microsoft Account / offline copy)?')) {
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
        $blChoice = Read-SbInput -Prompt 'Select suspension mode [1 / 2 / Q]'
        if ($null -eq $blChoice) { $blChoice = 'Q' }
        $bc = $blChoice.Trim().ToUpperInvariant()
        if ($bc -eq '1') { $rebootCount = [uint32]2; $suspendMode = 'AutoResume2'; break }
        if ($bc -eq '2') { $rebootCount = [uint32]0; $suspendMode = 'Indefinite'; break }
        if ($bc -eq 'Q') {
            Write-Host '[CANCELLED] BitLocker was left active and nothing was changed. Re-run when ready to suspend.' -ForegroundColor Yellow
            $script:ExitCode = 6
            return New-Object PSObject -Property @{ Passed = $false; SuspendMode = 'None' }
        }
        Write-Host '  Please enter 1, 2, or Q.' -ForegroundColor Yellow
    }

    $desc = if ($rebootCount -eq 2) { 'for 2 restarts (resumes automatically)' } else { 'until you turn it back on' }
    Write-Host ('[PLANNED] BitLocker on ' + $env:SystemDrive + ' will be suspended ' + $desc + ' after you confirm below.') -ForegroundColor Cyan
    return New-Object PSObject -Property @{ Passed = $true; SuspendMode = $suspendMode; RebootCount = $rebootCount; NeedsSuspend = $true }
}

function Invoke-SbBitLockerSuspension {
    # Applies the suspension chosen in Invoke-SbBitLockerSafetyGate, then verifies it.
    param(
        [Parameter(Mandatory = $true)]
        $Plan
    )
    if (-not $Plan.NeedsSuspend) { return $true }
    $suspended = Suspend-SbBitLocker -Drive $env:SystemDrive -RebootCount ([uint32]$Plan.RebootCount)
    $blVerify  = Get-SbBitLockerStatus -Drive $env:SystemDrive
    if (-not $suspended -or $blVerify.Active) {
        Write-Host ('[ERROR] Failed to suspend BitLocker / Device Encryption on ' + $env:SystemDrive + '. Nothing else was changed.') -ForegroundColor Red
        Write-Host '        On Windows Home (Device Encryption), pause or turn off Device Encryption' -ForegroundColor Gray
        Write-Host '        in Settings > Privacy & security (Windows 11) or Update & Security (Windows 10) > Device encryption, then retry.' -ForegroundColor Gray
        $script:ExitCode = 2
        return $false
    }
    $desc = if ([int]$Plan.RebootCount -eq 2) { 'for 2 restarts (resumes automatically)' } else { 'until manually re-enabled' }
    Write-Host ('[PASS] BitLocker protection suspended on ' + $env:SystemDrive + ' ' + $desc + '.') -ForegroundColor Green
    return $true
}

function Invoke-SbPowerSourceGate {
    Set-SbProgress -State 1 -Percent 64
    $pwr = Get-ToolkitPowerSource

    Write-Host ''
    Write-Host '[CHECK 5/7] Power source'
    Write-Host '----------------------------------------------------------------------------'
    Write-Host ('  Power source : ' + $pwr.Detail + ' (' + $pwr.State + ', ' + $pwr.Source + ')') -ForegroundColor $(if ($pwr.State -eq 'OnAc' -or $pwr.State -eq 'NoBattery') {'Green'} elseif ($pwr.State -eq 'OnBattery') {'Red'} else {'Gray'})
    Write-Host '  The firmware writes the new Secure Boot variables during the next restart.' -ForegroundColor Yellow
    Write-Host '  Losing power during that write can damage the UEFI boot variables.' -ForegroundColor Yellow
    Write-Host '----------------------------------------------------------------------------'

    if ($pwr.State -eq 'OnAc' -or $pwr.State -eq 'NoBattery') {
        Write-Host '[PASS] Mains power detected.' -ForegroundColor Green
        Write-Host ''
        return $true
    }
    if ($pwr.State -eq 'OnBattery') {
        # Standard word for going on despite a warning (shared Toolkit-Confirm)
        $ok = Read-ToolkitTypedConfirmation -Word 'CONTINUE' -Prompt 'This PC is on battery. Continue anyway' -Details @(
            'Plug in the charger first if you can, then run the script again.',
            'Type CONTINUE only if the PC will stay on mains power or a UPS through the next restart.'
        )
        if (-not $ok) {
            Write-Host '[ABORTED] Connect AC power and run the script again.' -ForegroundColor Yellow
            $script:ExitCode = 6
            return $false
        }
        Write-Host '[CONFIRMED] Operator typed CONTINUE on battery power.' -ForegroundColor Yellow
        Write-Host ''
        return $true
    }
    $ok = Read-ToolkitTypedConfirmation -Word 'CONTINUE' -Prompt 'The power source could not be detected. Continue anyway' -Details @(
        'Type CONTINUE only if the PC is on mains power or a UPS and will stay on it through the next restart.'
    )
    if (-not $ok) {
        Write-Host '[ABORTED] Connect reliable AC power and re-run this script.' -ForegroundColor Yellow
        $script:ExitCode = 6
        return $false
    }
    Write-Host '[CONFIRMED] Operator typed CONTINUE with an unknown power source.' -ForegroundColor Yellow
    Write-Host ''
    return $true
}

function Invoke-SbAvailableUpdatesStaging {
    param(
        [uint32]$TargetMask,
        [string]$SuspendMode,
        [bool]$SuspendedByThisRun = $false
    )
    $sbPath   = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'
    $servPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'

    Set-SbProgress -State 1 -Percent 82
    Write-Host ('[CHECK 7/7] Merging ' + ('0x{0:X4}' -f $TargetMask) + ' into AvailableUpdates and triggering servicing task...')

    try {
        if (-not (Test-Path -LiteralPath $sbPath)) { New-Item -Path $sbPath -Force | Out-Null }
        $curU32 = ConvertTo-SbUInt32Safe -Value (Get-ToolkitRegValue -Path $sbPath -Name 'AvailableUpdates')
        [uint32]$newVal = if ($null -ne $curU32) { [uint32]($curU32 -bor $TargetMask) } else { $TargetMask }
        $dwordVal = [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$newVal), 0)
        New-ItemProperty -Path $sbPath -Name 'AvailableUpdates' -Value $dwordVal -PropertyType DWord -Force | Out-Null
        Write-Host ('[STEP 1/3] AvailableUpdates set to ' + ('0x{0:X4}' -f $newVal) + ' [' + (Format-SbAvailableUpdatesFlags -Mask $newVal) + ']') -ForegroundColor Green
    } catch {
        Write-Host ('[ERROR] Failed to write AvailableUpdates: ' + $_.Exception.Message) -ForegroundColor Red
        Write-Host '        Cause: Endpoint security Tamper Protection or registry ACLs blocked the write.' -ForegroundColor Gray
        if ($SuspendedByThisRun) {
            # Nothing was staged, so the suspension has no purpose: turn protection back on.
            if (Resume-SbBitLocker -Drive $env:SystemDrive) {
                Write-Host ('        BitLocker protection on ' + $env:SystemDrive + ' was turned back on, because nothing was staged.') -ForegroundColor Yellow
            } else {
                Write-Host ('        BitLocker on ' + $env:SystemDrive + ' is still suspended. Turn it back on with: manage-bde -protectors -enable ' + $env:SystemDrive) -ForegroundColor Red
            }
        }
        Set-SbProgress -State 2 -Percent 100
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
                $r = Invoke-ToolkitNativeCommand -FilePath $schExe -Arguments @('/run', '/tn', '\Microsoft\Windows\PI\Secure-Boot-Update')
                if ($r.ExitCode -eq 0) { $taskTriggered = $true }
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-SbAvailableUpdatesStaging: ' + $_.Exception.Message) } }
    }
    if ($taskTriggered) {
        Write-Host '[PASS] Scheduled task triggered successfully.' -ForegroundColor Green
    } else {
        Write-Host '[WARN] Scheduled task did not start immediately (it may already be running or queued for next boot).' -ForegroundColor Yellow
    }

    Write-Host '[STEP 3/3] Waiting 10 seconds to inspect immediate servicing status...'
    for ($s = 1; $s -le 10; $s++) {
        Set-SbProgress -State 1 -Percent (82 + $s)
        Start-Sleep -Seconds 1
    }

    Set-SbProgress -State 1 -Percent 98
    Write-Host ''
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ' DIAGNOSTIC STATUS & ERROR CODE REPORT' -ForegroundColor Cyan
    Write-Host '============================================================================' -ForegroundColor Cyan

    $availAfter = ConvertTo-SbUInt32Safe -Value (Get-ToolkitRegValue -Path $sbPath   -Name 'AvailableUpdates')
    $availPol   = ConvertTo-SbUInt32Safe -Value (Get-ToolkitRegValue -Path $servPath -Name 'AvailableUpdatesPolicy')
    # Documented name is ConfidenceLevel; older builds used BucketConfidenceLevel (same order as the audit)
    $bucketConf = Get-ToolkitRegValue -Path $servPath -Name 'ConfidenceLevel'
    if ($null -eq $bucketConf) { $bucketConf = Get-ToolkitRegValue -Path $servPath -Name 'BucketConfidenceLevel' }
    $optOut     = Get-ToolkitRegValue -Path $sbPath   -Name 'HighConfidenceOptOut'
    $muOptIn    = Get-ToolkitRegValue -Path $sbPath   -Name 'MicrosoftUpdateManagedOptIn'
    $uefiStatus = Get-ToolkitRegValue -Path $servPath -Name 'UEFICA2023Status'
    $capAfter   = Get-ToolkitRegValue -Path $servPath -Name 'WindowsUEFICA2023Capable'
    $errCodeRaw = Get-ToolkitRegValue -Path $servPath -Name 'UEFICA2023Error'
    $errEvId    = Get-ToolkitRegValue -Path $servPath -Name 'UEFICA2023ErrorEvent'

    $evtInfo = $null
    $evtErr  = $null
    try { $evtInfo = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1801, 1808 } -MaxEvents 1 -ErrorAction Stop) | Select-Object -First 1 } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-SbAvailableUpdatesStaging: ' + $_.Exception.Message) } }
    try { $evtErr  = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1032, 1795, 1796, 1797, 1798, 1802, 1803 } -MaxEvents 1 -ErrorAction Stop) | Select-Object -First 1 } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-SbAvailableUpdatesStaging: ' + $_.Exception.Message) } }

    $availDisplay = if ($null -eq $availAfter -or $availAfter -eq 0) {
        '0x0000 (Cleared / Processed)'
    } elseif (($availAfter -band 0x1944) -ne 0) {
        ('0x{0:X4}' -f $availAfter) + ' (Pending Reboot: ' + (Format-SbAvailableUpdatesFlags -Mask $availAfter) + ')'
    } else {
        ('0x{0:X4}' -f $availAfter) + ' (Additive flags processed: ' + (Format-SbAvailableUpdatesFlags -Mask $availAfter) + ')'
    }

    Write-Host ('  AvailableUpdates Flag   : ' + $availDisplay)
    if ($null -ne $availPol) {
        Write-Host ('  AvailableUpdatesPolicy  : ' + ('0x{0:X4}' -f $availPol) + ' [' + (Format-SbAvailableUpdatesFlags -Mask $availPol) + ']') -ForegroundColor Cyan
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

    $errU32 = ConvertTo-SbUInt32Safe -Value $errCodeRaw
    if ($null -ne $errU32 -and $errU32 -ne 0) {
        $hex      = '0x{0:X8}' -f $errU32
        $evSuffix = if ($null -ne $errEvId -and [int]$errEvId -ne 0) { " | Event ID: $errEvId" } else { '' }
        Write-Host ('  UEFICA2023Error Code    : ' + $hex + ' (Raw: ' + $errCodeRaw + $evSuffix + ')') -ForegroundColor Red
        Write-Host ('  Detailed Explanation    : ' + (Get-SbErrorDescription -HexCode $hex)) -ForegroundColor Yellow
    } else {
        Write-Host '  UEFICA2023Error Code    : 0x00000000 (No errors reported)' -ForegroundColor Green
    }

    Write-Host ''
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Green
    Write-Host ' NEXT STEPS:' -ForegroundColor Green
    Write-Host ' 1. Perform a full Restart (not Fast Startup Shutdown) while on AC power.' -ForegroundColor White
    Write-Host ' 2. On many OEM models, TWO full restarts are required to commit KEK, DB,' -ForegroundColor White
    Write-Host '    and the 2023-signed Windows Boot Manager.' -ForegroundColor White
    Write-Host (' 3. Run ' + $script:SbCheckScript + ' after rebooting to confirm readiness.') -ForegroundColor White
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
    Set-SbProgress -State 1 -Percent 100
    $script:ExitCode = 0
}

function Confirm-SbEnrollment {
    # Typed confirmation before the first change: APPLY for the registry write and the
    # scheduled task, then SUSPEND when BitLocker must be suspended. Anything other than
    # the exact word cancels with exit code 6 and nothing is changed.
    param(
        [Parameter(Mandatory = $true)]
        $Mode,
        [Parameter(Mandatory = $true)]
        $BitLockerPlan
    )
    Write-Host ''
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
    Write-Host ' ABOUT TO CHANGE THIS PC:' -ForegroundColor Yellow
    if ($BitLockerPlan.NeedsSuspend) {
        Write-Host ('  - Suspend BitLocker on ' + $env:SystemDrive + $(if ([int]$BitLockerPlan.RebootCount -eq 2) { ' for 2 restarts' } else { ' until re-enabled' })) -ForegroundColor White
    }
    Write-Host ('  - Add ' + ('0x{0:X4}' -f [uint32]$Mode.Mask) + ' to HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot\AvailableUpdates') -ForegroundColor White
    Write-Host '  - Start the \Microsoft\Windows\PI\Secure-Boot-Update scheduled task' -ForegroundColor White
    Write-Host '  Firmware (UEFI) variables are written by Windows during the next restarts.' -ForegroundColor Gray
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
    # Read-ToolkitTypedConfirmation sets the "waiting for input" state itself (Toolkit-Confirm 1.0.1)
    $ok = Read-ToolkitTypedConfirmation -Word 'APPLY' -Prompt 'Type APPLY and press ENTER to make these changes (anything else cancels)'
    if ($ok -and $BitLockerPlan.NeedsSuspend) {
        # BitLocker suspension is its own risky step, with its own standard word
        $ok = Read-ToolkitTypedConfirmation -Word 'SUSPEND' -Prompt ('Type SUSPEND and press ENTER to suspend BitLocker on ' + $env:SystemDrive + ' (anything else cancels)') -Details @(
            $(if ([int]$BitLockerPlan.RebootCount -eq 2) { 'Protection resumes by itself after 2 restarts.' } else { ('Protection stays off until you run: manage-bde -protectors -enable ' + $env:SystemDrive) }),
            'Keep the Recovery Key at hand in case the PC asks for it anyway.'
        )
    }
    if (-not $ok) {
        Write-Host '[CANCELLED] Nothing was changed.' -ForegroundColor Yellow
        $script:ExitCode = 6
        return $false
    }
    return $true
}

function Invoke-SbEnrollment {
    $os = Get-SbOsInfo
    $title = if ($script:SbTrack -eq 'Main') { 'Secure Boot 2023 Certificate Enrollment (Windows 11 25H2 and newer)' } else { 'Secure Boot 2023 Certificate Enrollment (Windows 10 and Windows 11 24H2 and older)' }
    Write-SbBanner -Title $title -OsInfo $os
    if (-not (Test-SbTrackMatchesOs -OsInfo $os -Kind 'Update')) { return }

    # Read-only gates first: nothing is changed until the typed confirmation.
    $uefiState = Test-SbUefiAndComplianceGate
    if ($null -eq $uefiState) { return }
    if (-not (Test-SbTaskAndPayloadGate)) { return }

    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') {
        Test-SbPendingRebootAndFirmwareGate -SkipPrompt | Out-Null
        if ($script:ExitCode -ne 0) { return }
        Write-Host ''
        Write-Host '[INFO] /NonInteractive: read-only pre-flight checks finished. Enrollment needs an operator' -ForegroundColor Cyan
        Write-Host '       at the keyboard, so nothing was changed. Run without /NonInteractive to enroll.' -ForegroundColor Cyan
        $script:ExitCode = 0
        return
    }
    if (-not (Test-SbPendingRebootAndFirmwareGate)) { return }

    $mode = Select-SbDeploymentMode -Has2023 $uefiState.Has2023
    if ($null -eq $mode) { return }

    if (-not (Invoke-SbPowerSourceGate)) { return }

    $blPlan = Invoke-SbBitLockerSafetyGate
    if (-not $blPlan.Passed) { return }

    if (-not (Confirm-SbEnrollment -Mode $mode -BitLockerPlan $blPlan)) { return }
    if (-not (Invoke-SbBitLockerSuspension -Plan $blPlan)) { return }

    Invoke-SbAvailableUpdatesStaging -TargetMask $mode.Mask -SuspendMode $blPlan.SuspendMode -SuspendedByThisRun ([bool]$blPlan.NeedsSuspend)
}
