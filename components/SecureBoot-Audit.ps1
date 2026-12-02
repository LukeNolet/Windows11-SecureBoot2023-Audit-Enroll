# ============================================================================
# Component : SecureBoot-Audit
# Version   : 4.4.0
# Requires  : Windows PowerShell 5.1, Set-StrictMode 2.0 safe
# Depends on: SecureBoot-Common.ps1, components/shared/Toolkit-SafeHelpers.ps1
# Purpose   : Read-only Secure Boot 2023 readiness audit: UEFI and Secure Boot
#             state, SetupMode, TPM, db/KEK certificates, servicing registry
#             and events, antivirus, BitLocker, then a verdict and exit code.
#             Nothing here changes the system.
# ============================================================================
Set-StrictMode -Version 2.0

function Show-SbTpmReadiness {
    param(
        [bool]$IsWin11,
        [System.Collections.Generic.List[string]]$Advisories
    )
    $tpmSpec  = $null
    $win32Tpm = $null
    try {
        $win32Tpm = @(Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftTpm' -ClassName 'Win32_Tpm' -ErrorAction Stop) | Select-Object -First 1
        if ($null -ne $win32Tpm -and ($win32Tpm.PSObject.Properties.Name -contains 'SpecVersion') -and -not [string]::IsNullOrEmpty($win32Tpm.SpecVersion)) {
            $tpmSpec = ([string]$win32Tpm.SpecVersion).Split(',')[0].Trim()
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Show-SbTpmReadiness: ' + $_.Exception.Message) } }

    $tpmQueried = $false
    $tpmPresent = $false
    $tpmReady   = $false
    try {
        $tpm = Get-Tpm -ErrorAction Stop
        $tpmPresent = [bool]$tpm.TpmPresent
        $tpmReady   = [bool]$tpm.TpmReady
        $tpmQueried = $true
    } catch {
        if ($null -ne $win32Tpm) {
            $tpmQueried = $true
            $tpmPresent = $true
            $en = ($win32Tpm.PSObject.Properties.Name -contains 'IsEnabled_InitialValue') -and [bool]$win32Tpm.IsEnabled_InitialValue
            $ac = ($win32Tpm.PSObject.Properties.Name -contains 'IsActivated_InitialValue') -and [bool]$win32Tpm.IsActivated_InitialValue
            $tpmReady = ($en -and $ac)
        }
    }

    if (-not $tpmQueried) {
        Write-Host '[3/8] TPM Readiness       : Unable to query TPM status' -ForegroundColor Yellow
        return
    }

    $specLabel = if ($tpmSpec) { "TPM $tpmSpec" } else { 'TPM (Spec Unknown)' }
    if ($tpmPresent -and $tpmReady) {
        if ($tpmSpec -and $tpmSpec -notmatch '^2\.') {
            Write-Host ("[3/8] TPM Readiness       : PRESENT & READY ($specLabel - Windows 10 compatible; TPM 2.0 required for Windows 11)") -ForegroundColor Yellow
            $Advisories.Add("TPM $tpmSpec detected. UEFI Secure Boot 2023 CA updates work on Windows 10, but Windows 11 requires TPM 2.0.")
        } else {
            Write-Host ("[3/8] TPM Readiness       : PRESENT & READY ($specLabel)") -ForegroundColor Green
        }
        return
    }
    if ($tpmPresent) {
        Write-Host ("[3/8] TPM Readiness       : PRESENT BUT NOT INITIALIZED ($specLabel, TpmReady = False)") -ForegroundColor Yellow
        $Advisories.Add('TPM is present but not initialized. Run Initialize-Tpm in elevated PowerShell or enable/clear TPM in UEFI/BIOS if required for BitLocker or Windows 11.')
        return
    }
    Write-Host '[3/8] TPM Readiness       : NOT DETECTED OR DISABLED IN BIOS' -ForegroundColor Yellow
    if ($IsWin11) {
        $Advisories.Add('TPM 2.0 is not detected on this Windows 11 device. Enable TPM 2.0 in UEFI/BIOS for BitLocker PCR[7] and full platform compliance.')
    } else {
        $Advisories.Add('No TPM detected (advisory only on Windows 10; UEFI Secure Boot 2023 CA updates can still proceed without TPM).')
    }
}

function Show-SbCertInventory {
    param($Certs)
    # The 2011 certificates reached their expiry dates in 2026 (KEK CA 2011 and UEFI CA 2011
    # in June, Windows Production PCA 2011 in October). Devices keep booting, but they can
    # no longer receive new boot-security updates signed only by the 2011 chain.
    Write-Host '[4/8] UEFI db certificates (what firmware trusts to boot):'
    Write-Host ('      - Microsoft Windows Production PCA 2011 (Windows, 2011) : ' + $(if ($Certs.Has2011) {'PRESENT (expiry Oct 2026)'} else {'absent'})) -ForegroundColor $(if ($Certs.Has2011) {'Green'} else {'Gray'})
    Write-Host ('      - Windows UEFI CA 2023 (Windows, 2023)                  : ' + $(if ($Certs.Has2023) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($Certs.Has2023) {'Green'} else {'Yellow'})
    Write-Host ('      - Microsoft Corporation UEFI CA 2011 (third-party, 2011): ' + $(if ($Certs.Has3p2011) {'PRESENT (expiry Jun 2026)'} else {'not present (optional)'})) -ForegroundColor $(if ($Certs.Has3p2011) {'Cyan'} else {'DarkGray'})
    Write-Host ('      - Microsoft UEFI CA 2023 (third-party, 2023)            : ' + $(if ($Certs.Has3p2023) {'PRESENT'} elseif ($Certs.Has3p2011) {'MISSING'} else {'not needed (no 2011 third-party CA)'})) -ForegroundColor $(if ($Certs.Has3p2023) {'Green'} elseif ($Certs.Has3p2011) {'Yellow'} else {'DarkGray'})
    Write-Host ('      - Microsoft Option ROM UEFI CA 2023 (option ROMs, 2023) : ' + $(if ($Certs.HasOptRom2023) {'PRESENT'} elseif ($Certs.Has3p2011) {'MISSING'} else {'not needed (no 2011 third-party CA)'})) -ForegroundColor $(if ($Certs.HasOptRom2023) {'Green'} elseif ($Certs.Has3p2011) {'Yellow'} else {'DarkGray'})

    Set-SbProgress -State 1 -Percent 60
    if (-not $Certs.KekQueried) {
        Write-Host '[5/8] UEFI KEK certificates: unable to read the KEK variable' -ForegroundColor Yellow
        return
    }
    Write-Host '[5/8] UEFI KEK certificates (what may update db and DBX):'
    Write-Host ('      - Microsoft Corporation KEK CA 2011                     : ' + $(if ($Certs.Kek2011) {'PRESENT (expiry Jun 2026)'} else {'absent'})) -ForegroundColor $(if ($Certs.Kek2011) {'Green'} else {'Gray'})
    Write-Host ('      - Microsoft Corporation KEK 2K CA 2023                  : ' + $(if ($Certs.Kek2023) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($Certs.Kek2023) {'Green'} else {'Yellow'})
}

function Get-SbRebootEventStartTime {
    # The later of "14 days ago" and the last start of Windows (Win32_OperatingSystem
    # LastBootUpTime). Fast Startup shutdowns do not count as a start, which matches the
    # advice to do a full restart.
    $since = (Get-Date).AddDays(-14)
    try {
        $os = @(Get-CimInstance -ClassName 'Win32_OperatingSystem' -ErrorAction Stop) | Select-Object -First 1
        $boot = Get-ToolkitSafeProperty -InputObject $os -PropertyName 'LastBootUpTime' -DefaultValue $null
        if ($null -ne $boot) {
            $bootDt = [datetime]$boot
            if ($bootDt -gt $since) { $since = $bootDt }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-SbRebootEventStartTime: ' + $_.Exception.Message) } }
    return $since
}

function Invoke-SbServicingAndEventAudit {
    param(
        $Certs,
        [System.Collections.Generic.List[string]]$ActionItems,
        [System.Collections.Generic.List[string]]$Advisories
    )
    $sbPath   = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'
    $servPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'

    $availU32    = ConvertTo-SbUInt32Safe -Value (Get-ToolkitRegValue -Path $sbPath   -Name 'AvailableUpdates')
    $optOut      = Get-ToolkitRegValue -Path $sbPath   -Name 'HighConfidenceOptOut'
    $muOptIn     = Get-ToolkitRegValue -Path $sbPath   -Name 'MicrosoftUpdateManagedOptIn'
    $availPolU32 = ConvertTo-SbUInt32Safe -Value (Get-ToolkitRegValue -Path $servPath -Name 'AvailableUpdatesPolicy')
    # Documented names are ConfidenceLevel and BucketHash; older builds used BucketConfidenceLevel / BucketId
    $bucketConf  = Get-ToolkitRegValue -Path $servPath -Name 'ConfidenceLevel'
    if ($null -eq $bucketConf) { $bucketConf = Get-ToolkitRegValue -Path $servPath -Name 'BucketConfidenceLevel' }
    $bucketId    = Get-ToolkitRegValue -Path $servPath -Name 'BucketHash'
    if ($null -eq $bucketId) { $bucketId = Get-ToolkitRegValue -Path $servPath -Name 'BucketId' }
    $status      = Get-ToolkitRegValue -Path $servPath -Name 'UEFICA2023Status'
    $capable     = Get-ToolkitRegValue -Path $servPath -Name 'WindowsUEFICA2023Capable'
    $errU32      = ConvertTo-SbUInt32Safe -Value (Get-ToolkitRegValue -Path $servPath -Name 'UEFICA2023Error')
    $errEvent    = Get-ToolkitRegValue -Path $servPath -Name 'UEFICA2023ErrorEvent'

    $fw     = Get-SbFirmwareInfo
    $fwVer  = $fw.Version
    $fwDate = $fw.Date

    # Additive pending mask excludes 0x4000 (conditional modifier remains set after completion)
    $pendingAdditiveBits = ($null -ne $availU32) -and (($availU32 -band 0x1944) -ne 0)
    $revocationBits      = ($null -ne $availU32) -and (($availU32 -band 0x0682) -ne 0)
    $isStaged            = $pendingAdditiveBits -or ($status -eq 'InProgress') -or ($status -eq 'PendingReboot')

    $sbTaskInfo = Get-SbTaskSafe
    $sbBins     = @(Get-ChildItem -LiteralPath (Join-Path $env:WINDIR 'System32\SecureBootUpdates') -Filter '*.bin' -ErrorAction SilentlyContinue)

    $winCs      = Get-SbWinCsSecureBootStatus

    # TPM-WMI events (System log), Microsoft KB5016061: 1808 = device has updated
    # Secure Boot CA/keys, 1801 = certificates updated but not yet applied to firmware,
    # 1800 = reboot required, 1032/1795/1796/1797/1798/1802/1803 = errors or blocks.
    $fwInfoEvent = $null
    $fwErrEvent  = $null
    $rebootEvent = $null
    try { $fwInfoEvent = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1801, 1808 } -MaxEvents 1 -ErrorAction Stop) | Select-Object -First 1 } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-SbServicingAndEventAudit: ' + $_.Exception.Message) } }
    try { $fwErrEvent  = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1032, 1795, 1796, 1797, 1798, 1802, 1803 } -MaxEvents 1 -ErrorAction Stop) | Select-Object -First 1 } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-SbServicingAndEventAudit: ' + $_.Exception.Message) } }
    # 1800 counts only when it was logged after the last start: once the PC has restarted,
    # that reboot request has been served and must not keep the verdict at "staged".
    $rebootSince = Get-SbRebootEventStartTime
    try { $rebootEvent = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1800; StartTime = $rebootSince } -MaxEvents 1 -ErrorAction Stop) | Select-Object -First 1 } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-SbServicingAndEventAudit: ' + $_.Exception.Message) } }

    $bootMgrReady   = if ($null -ne $capable) { [int]$capable -ge 2 } else { ($status -eq 'Updated') }
    $fully2023Ready = $Certs.Has2023 -and $Certs.Kek2023 -and $bootMgrReady -and (-not $Certs.Needs3p2023) -and (-not $isStaged)

    $capableText = switch ($capable) {
        0 { '0 (Windows UEFI CA 2023 not in db yet)' }
        1 { '1 (Windows UEFI CA 2023 in db; 2023-signed boot manager not active yet)' }
        2 { '2 (Windows UEFI CA 2023 in db and booting the 2023-signed boot manager)' }
        default { if ($null -eq $capable) { 'Not reported (older build, or the servicing task has not run yet)' } else { [string]$capable } }
    }

    Write-Host '[6/8] Servicing status, policy, firmware and TPM-WMI events:'
    if (-not [string]::IsNullOrEmpty($fwVer)) {
        $fwLabel = if (-not [string]::IsNullOrEmpty($fwDate)) { "$fwVer (Date: $fwDate)" } else { $fwVer }
        Write-Host ('      - OEM UEFI/BIOS Firmware : ' + $fwLabel) -ForegroundColor Gray
    }
    Write-Host ('      - UEFICA2023Status       : ' + $(if ($status) { $status } else { 'NotStarted / Not Reported' })) -ForegroundColor $(if ($status -eq 'Updated') {'Green'} elseif ($status -eq 'InProgress' -or $status -eq 'PendingReboot') {'Cyan'} elseif ($status -eq 'Failed') {'Red'} else {'White'})
    Write-Host ('      - WindowsUEFICA2023Cap.  : ' + $capableText) -ForegroundColor $(if ($capable -eq 2) {'Green'} elseif ($capable -eq 1) {'Cyan'} else {'Yellow'})
    Write-Host ('      - AvailableUpdates       : ' + $(if ($null -ne $availU32) { ('0x{0:X4}' -f $availU32) + ' [' + (Format-SbAvailableUpdatesFlags -Mask $availU32) + ']' } else { 'Not Set' }))
    if ($null -ne $availPolU32) {
        Write-Host ('      - AvailableUpdatesPolicy : ' + ('0x{0:X4}' -f $availPolU32) + ' [' + (Format-SbAvailableUpdatesFlags -Mask $availPolU32) + ']') -ForegroundColor Cyan
    }
    if ($revocationBits) {
        Write-Host '      - [!] DBX REVOCATION BIT : Irreversible revocation/anti-rollback flag detected in AvailableUpdates!' -ForegroundColor Red
        $Advisories.Add('DBX/SBAT/SVN revocation flag is staged in AvailableUpdates. Confirm Windows UEFI CA 2023 is enrolled and recovery/boot media is rebuilt before rebooting.')
    }
    if ($optOut -eq 1) {
        Write-Host '      - HighConfidenceOptOut   : 1 (opted out of automatic deployment by Windows Update)' -ForegroundColor Yellow
    } else {
        Write-Host '      - HighConfidenceOptOut   : not set (automatic deployment allowed)' -ForegroundColor Green
    }
    if ($null -ne $muOptIn) {
        Write-Host ('      - MicrosoftUpdateManagedOptIn: ' + $muOptIn + $(if ([int]$muOptIn -ne 0) { ' (opted in)' } else { ' (opted out)' })) -ForegroundColor Gray
    }
    if (-not [string]::IsNullOrEmpty([string]$bucketConf)) {
        $bSuffix = if (-not [string]::IsNullOrEmpty([string]$bucketId)) { " (bucket hash: $bucketId)" } else { '' }
        Write-Host ('      - Rollout confidence     : ' + $bucketConf + $bSuffix) -ForegroundColor Gray
    }
    Write-Host ('      - WinCS (WinCsFlags.exe) : ' + $winCs.Summary) -ForegroundColor Gray
    if ($sbTaskInfo.Exists) {
        Write-Host ('      - Secure-Boot-Update Task: ' + $sbTaskInfo.State + ' | Payloads: ' + $sbBins.Count + ' .bin file(s)') -ForegroundColor $(if (-not $sbTaskInfo.Disabled -and $sbBins.Count -gt 0) {'Green'} else {'Yellow'})
    } else {
        Write-Host ('      - Secure-Boot-Update Task: NOT FOUND | Payloads: ' + $sbBins.Count + ' .bin file(s)') -ForegroundColor Yellow
        $Advisories.Add('The \Microsoft\Windows\PI\Secure-Boot-Update task was not found. Install current Windows Cumulative Updates (or Windows 10 ESU/LTSC updates) before running ' + $script:SbUpdateScript + '.')
    }

    if ($null -ne $fwInfoEvent) {
        $evtNote = if ($fwInfoEvent.Id -eq 1808) { 'device has updated Secure Boot CA/keys' } else { 'certificates updated but not yet applied to firmware' }
        Write-Host ('      - Latest Status Event    : TPM-WMI Event ID ' + $fwInfoEvent.Id + ' (' + $evtNote + ' at ' + $fwInfoEvent.TimeCreated + ')') -ForegroundColor $(if ($fwInfoEvent.Id -eq 1808) {'Green'} else {'Cyan'})
    }
    if ($null -ne $fwErrEvent) {
        $errNote = switch ($fwErrEvent.Id) {
            1032 { 'not applied: known incompatibility with the current BitLocker configuration' }
            1795 { 'firmware returned an error while updating db, DBX or KEK' }
            1796 { 'unexpected error while updating a Secure Boot variable' }
            1797 { 'Windows UEFI CA 2023 is not present in db' }
            1798 { 'boot manager is not signed with Windows UEFI CA 2023' }
            1802 { 'blocked by a known firmware or hardware issue' }
            1803 { 'no PK-signed KEK found for this device (OEM key provisioning)' }
            default { 'Secure Boot update error' }
        }
        $superseded = ($null -ne $fwInfoEvent -and $fwInfoEvent.Id -eq 1808 -and $fwInfoEvent.TimeCreated -ge $fwErrEvent.TimeCreated)
        if ($superseded -or $fully2023Ready) {
            Write-Host ('      - Historical Blocker Evt : TPM-WMI Event ID ' + $fwErrEvent.Id + ' (' + $errNote + ' at ' + $fwErrEvent.TimeCreated + ' - superseded)') -ForegroundColor DarkGray
        } else {
            Write-Host ('      - Latest Blocker Event   : TPM-WMI Event ID ' + $fwErrEvent.Id + ' (' + $errNote + ' at ' + $fwErrEvent.TimeCreated + ')') -ForegroundColor Yellow
            if ($fwErrEvent.Id -eq 1032) {
                $ActionItems.Add('RESOLVE BITLOCKER BLOCK (Event ID 1032): Verify recovery key backup, then run ' + $script:SbUpdateScript + ' to suspend BitLocker (-rc 2 or -rc 0) before rebooting.')
            } else {
                $ActionItems.Add('RESOLVE FIRMWARE EVENT (Event ID ' + $fwErrEvent.Id + ' - ' + $errNote + '): Install the latest OEM BIOS/UEFI firmware update, reboot once, then run ' + $script:SbUpdateScript + '.')
            }
        }
    }

    if ($null -ne $rebootEvent -and -not $fully2023Ready) {
        Write-Host ('      - Reboot Required Event  : TPM-WMI Event ID 1800 at ' + $rebootEvent.TimeCreated + ' (restart to continue the update)') -ForegroundColor Cyan
        $isStaged = $true
    }

    if ($null -ne $errU32 -and $errU32 -ne 0) {
        $hexErr      = '0x{0:X8}' -f $errU32
        $errEvSuffix = if ($null -ne $errEvent -and [int]$errEvent -ne 0) { " (Event ID $errEvent)" } else { '' }
        Write-Host ('      - Last Servicing Error   : ' + $hexErr + $errEvSuffix) -ForegroundColor Red
        Write-Host ('        Detail                 : ' + (Get-SbErrorDescription -HexCode $hexErr)) -ForegroundColor Yellow
        if (-not $fully2023Ready) {
            $ActionItems.Add('RESOLVE SERVICING ERROR (' + $hexErr + $errEvSuffix + '): Previous Secure Boot update reported an error. Install latest OEM BIOS/UEFI firmware and Windows Cumulative Updates, then run ' + $script:SbUpdateScript + '.')
        }
    }

    return New-Object PSObject -Property @{
        BootMgrReady   = $bootMgrReady
        Fully2023Ready = $fully2023Ready
        IsStaged       = $isStaged
    }
}

function Show-SbEndpointSecurity {
    $avList = New-Object System.Collections.Generic.List[string]
    try {
        $scAv = @(Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop)
        foreach ($a in $scAv) {
            if ($null -eq $a -or -not ($a.PSObject.Properties.Name -contains 'displayName')) { continue }
            $dn = [string]$a.displayName
            if ([string]::IsNullOrEmpty($dn) -or $dn -eq 'Windows Defender' -or $dn -eq 'Microsoft Defender Antivirus') { continue }
            if (-not $avList.Contains($dn)) { $avList.Add($dn) }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Show-SbEndpointSecurity: ' + $_.Exception.Message) } }

    $tpOn      = $false
    $tpChecked = $false
    try {
        if (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) {
            $mp = Get-MpComputerStatus -ErrorAction Stop
            if ($null -ne $mp -and ($mp.PSObject.Properties.Name -contains 'IsTamperProtected')) {
                $tpOn      = [bool]$mp.IsTamperProtected
                $tpChecked = $true
            }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Show-SbEndpointSecurity: ' + $_.Exception.Message) } }
    if (-not $tpChecked) {
        $tpVal = Get-ToolkitRegValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Features' -Name 'TamperProtection'
        $tpOn  = ($tpVal -eq 5 -or $tpVal -eq 1)
    }

    Write-Host '[7/8] Endpoint security and Tamper Protection:'
    if ($avList.Count -gt 0) {
        Write-Host ('      - Third-party antivirus  : DETECTED (' + ($avList -join ', ') + ')') -ForegroundColor Yellow
    } else {
        Write-Host '      - Third-party antivirus  : none detected (or Security Center unavailable)' -ForegroundColor Green
    }
    Write-Host ('      - Defender Tamper Protection: ' + $(if ($tpOn) {'ON'} else {'off or not enforced'}))
    return ,$avList
}

function Show-SbAuditVerdictAndWarnings {
    param(
        [bool]$BlockerFound,
        $Certs,
        $Servicing,
        $AvList,
        $BitLocker,
        [string]$RecText,
        [System.Collections.Generic.List[string]]$ActionItems,
        [System.Collections.Generic.List[string]]$Advisories
    )
    Write-Host ''
    Write-Host '============================================================================'
    if ($BlockerFound) {
        Write-Host ' FINAL VERDICT: NOT READY - Hardware/Firmware blockers must be fixed first.' -ForegroundColor Red
        $script:ExitCode = 4
        Set-SbProgress -State 2 -Percent 100
    } elseif ($Servicing.Fully2023Ready) {
        $readyMsg = if ($Certs.Has2011) { ' FINAL VERDICT: FULLY READY - 2023 DB, KEK 2023 & 2023 Boot Manager active.' } else { ' FINAL VERDICT: FULLY READY - 2023-native Secure Boot trust chain active.' }
        Write-Host $readyMsg -ForegroundColor $(if ($Certs.Has2011) {'Green'} else {'Cyan'})
        $script:ExitCode = 0
        Set-SbProgress -State 1 -Percent 100
    } elseif ($Servicing.IsStaged) {
        Write-Host ' FINAL VERDICT: UPDATE STAGED - Reboot required to commit queued 2023 updates.' -ForegroundColor Cyan
        $ActionItems.Add('REBOOT TO APPLY STAGED UPDATES: Connect AC power, ensure BitLocker is suspended/off with recovery key backed up, and perform 1-2 full restarts.')
        $script:ExitCode = 20
        Set-SbProgress -State 4 -Percent 100
    } elseif ($Certs.Has2023) {
        Write-Host ' FINAL VERDICT: PARTIAL 2023 ENROLLMENT - DB cert present, remaining items pending.' -ForegroundColor Yellow
        $missingParts = New-Object System.Collections.Generic.List[string]
        if (-not $Certs.Kek2023)          { $missingParts.Add('KEK 2K CA 2023 (0x0004 / OEM BIOS)') }
        if (-not $Servicing.BootMgrReady) { $missingParts.Add('2023-signed boot manager (0x0100)') }
        if ($Certs.Needs3p2023)           { $missingParts.Add('Microsoft UEFI CA 2023 / Option ROM UEFI CA 2023 (0x1000, 0x0800)') }
        $ActionItems.Add('COMPLETE 2023 ROLLOUT (' + ($missingParts -join ', ') + '): Run ' + $script:SbUpdateScript + ' using Mode 1 (0x5944) and check OEM BIOS updates.')
        $script:ExitCode = 10
        Set-SbProgress -State 4 -Percent 100
    } else {
        Write-Host ' FINAL VERDICT: ACTION NEEDED - Missing Windows UEFI CA 2023.' -ForegroundColor Yellow
        $ActionItems.Add('ENROLL 2023 SECURE BOOT CERTIFICATES: Connect AC power, confirm BitLocker recovery key backup, and run ' + $script:SbUpdateScript + ' (1-2 reboots may be required).')
        $script:ExitCode = 10
        Set-SbProgress -State 4 -Percent 100
    }
    Write-Host '============================================================================'

    $avItems = @($AvList | Where-Object { -not [string]::IsNullOrEmpty($_) })
    if ($avItems.Count -gt 0 -and ($script:ExitCode -eq 10 -or $script:ExitCode -eq 20)) {
        Write-Host ''
        Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
        Write-Host (' [!] ENDPOINT SECURITY INTERFERENCE WARNING: ' + ($avItems -join ', ')) -ForegroundColor Yellow
        Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
        Write-Host '  Third-party Endpoint Security / Tamper Protection can block writes to' -ForegroundColor White
        Write-Host '  HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot or UEFI NVRAM variables,' -ForegroundColor White
        Write-Host '  resulting in error 0x80070005 / 0xC0000022.' -ForegroundColor White
        Write-Host ('  ACTION: If ' + $script:SbUpdateScript + ' fails with Access Denied, temporarily') -ForegroundColor Gray
        Write-Host '          pause Tamper Protection in your management console or enroll' -ForegroundColor Gray
        Write-Host '          2023 keys before deploying endpoint security/management agents.' -ForegroundColor Gray
        Write-Host '----------------------------------------------------------------------------' -ForegroundColor Yellow
    }

    if ($ActionItems.Count -gt 0) {
        Write-Host ''
        Write-Host 'REQUIRED ACTION STEPS:' -ForegroundColor Yellow
        for ($i = 0; $i -lt $ActionItems.Count; $i++) {
            Write-Host ('  ' + ($i + 1) + '. ' + $ActionItems[$i]) -ForegroundColor White
        }
    }

    if ($Advisories.Count -gt 0) {
        Write-Host ''
        Write-Host 'ADVISORIES:' -ForegroundColor Cyan
        for ($j = 0; $j -lt $Advisories.Count; $j++) {
            Write-Host ('  ' + ($j + 1) + '. ' + $Advisories[$j]) -ForegroundColor Gray
        }
    }

    if ($script:ExitCode -ne 10 -and $script:ExitCode -ne 20) { return }

    Write-Host ''
    if (-not $BitLocker.Active -and $BitLocker.State -ne 'Unknown') {
        Write-Host ('[BITLOCKER CHECK] Safe to proceed: BitLocker is OFF or SUSPENDED (' + $BitLocker.Detail + ').') -ForegroundColor Green
        return
    }
    Write-Host '****************************************************************************' -ForegroundColor Red
    Write-Host '  [!] CRITICAL WARNING: BITLOCKER / DEVICE ENCRYPTION ACTIVE OR UNKNOWN ON ' -NoNewline -ForegroundColor White -BackgroundColor Red
    Write-Host ($env:SystemDrive + '  ') -ForegroundColor White -BackgroundColor Red
    Write-Host '****************************************************************************' -ForegroundColor Red
    Write-Host ('  Status Detected : ' + $BitLocker.Detail) -ForegroundColor Yellow
    Write-Host ('  Recovery Key    : ' + $RecText) -ForegroundColor $(if ($BitLocker.HasRecoveryPassword -eq $true) {'Cyan'} else {'Red'})
    Write-Host ''
    Write-Host '  ACTION REQUIRED BEFORE REBOOTING:' -ForegroundColor Yellow
    Write-Host '  1. Verify your 48-digit BitLocker Recovery Key is safely backed up' -ForegroundColor White
    Write-Host '     (Entra ID / Active Directory / Microsoft Account / offline copy).' -ForegroundColor White
    Write-Host ('  2. Run ' + $script:SbUpdateScript + ' (it prompts to suspend BitLocker across') -ForegroundColor White
    Write-Host '     reboots before staging Secure Boot certificate updates).' -ForegroundColor White
    Write-Host ''
    Write-Host '  WHY THIS MATTERS:' -ForegroundColor Red
    Write-Host '  - Updating UEFI DB/KEK or Boot Manager changes TPM PCR[7] measurements.' -ForegroundColor Gray
    Write-Host '  - Without suspending BitLocker first, Windows will prompt for the' -ForegroundColor Gray
    Write-Host '    48-digit BitLocker Recovery Key at startup.' -ForegroundColor Gray
    Write-Host '****************************************************************************' -ForegroundColor Red
}

function Invoke-SbAudit {
    $os = Get-SbOsInfo
    $title = if ($script:SbTrack -eq 'Main') { 'Secure Boot 2023 Readiness Audit (Windows 11 25H2 and newer, read-only)' } else { 'Secure Boot 2023 Readiness Audit (Windows 10 and Windows 11 24H2 and older, read-only)' }
    Write-SbBanner -Title $title -OsInfo $os
    if (-not (Test-SbTrackMatchesOs -OsInfo $os -Kind 'Check')) { return }

    Import-Module SecureBoot -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
    $actionItems  = New-Object System.Collections.Generic.List[string]
    $advisories   = New-Object System.Collections.Generic.List[string]
    $blockerFound = $false

    # [1/8] UEFI Boot Mode & Secure Boot State
    Set-SbProgress -State 1 -Percent 15
    $sbInfo = Get-SbStateSafe
    if (-not $sbInfo.Supported) {
        Write-Host ('[1/8] Secure Boot state   : NOT AVAILABLE, PC boots in Legacy BIOS (CSM) mode (' + $sbInfo.Source + ')') -ForegroundColor Red
        Write-SbLegacyBiosRedirect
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

    # [2/8] UEFI Firmware Mode (SetupMode)
    Set-SbProgress -State 1 -Percent 25
    try {
        $setupModeVar = Get-SecureBootUEFI -Name SetupMode -ErrorAction Stop
        if ($null -eq $setupModeVar -or $null -eq $setupModeVar.Bytes -or $setupModeVar.Bytes.Length -eq 0) {
            throw 'Empty SetupMode variable'
        }
        if ($setupModeVar.Bytes[0] -eq 0) {
            Write-Host '[2/8] UEFI Firmware Mode  : User/Deployed Mode (SetupMode = 0 - Ready)' -ForegroundColor Green
        } else {
            Write-Host '[2/8] UEFI Firmware Mode  : Setup Mode (SetupMode = 1 - Keys Unprovisioned)' -ForegroundColor Red
            $blockerFound = $true
            $actionItems.Add('RESTORE FACTORY SECURE BOOT KEYS: Firmware is in SetupMode (1). Enter UEFI/BIOS -> Secure Boot -> Restore Factory Keys / Install Default Keys -> Save & Reboot.')
        }
    } catch {
        Write-Host '[2/8] UEFI Firmware Mode  : Unable to query SetupMode variable' -ForegroundColor Yellow
    }

    # [3/8] TPM Hardware & Spec Version (TPM 1.2 vs TPM 2.0)
    Set-SbProgress -State 1 -Percent 35
    Show-SbTpmReadiness -IsWin11 $os.IsWin11 -Advisories $advisories

    # [4/8] & [5/8] Enrolled UEFI DB & KEK Certificates
    Set-SbProgress -State 1 -Percent 48
    $certs = Get-SbUefiCertInventory
    if ($null -ne $certs.DbError) {
        Write-Host ('[4/8] UEFI db certificates: ERROR reading the db variable (' + $certs.DbError + ')') -ForegroundColor Red
        Set-SbProgress -State 2 -Percent 100
        $script:ExitCode = 1
        return
    }
    Show-SbCertInventory -Certs $certs

    # [6/8] Servicing Status, Policy, Firmware Telemetry & TPM-WMI Events
    Set-SbProgress -State 1 -Percent 72
    $servicing = Invoke-SbServicingAndEventAudit -Certs $certs -ActionItems $actionItems -Advisories $advisories

    # [7/8] Endpoint Security & Defender Tamper Protection
    Set-SbProgress -State 1 -Percent 84
    $avList = Show-SbEndpointSecurity

    # [8/8] BitLocker / Device Encryption & Recovery Key Check
    Set-SbProgress -State 1 -Percent 92
    $bl = Get-SbBitLockerStatus -Drive $env:SystemDrive
    $recText = if ($bl.HasRecoveryPassword -eq $true) { 'Recovery Password Protector PRESENT' } elseif ($bl.HasRecoveryPassword -eq $false) { 'NO Recovery Password Protector Found!' } else { 'Recovery Protector Not Verified' }
    Write-Host '[8/8] BitLocker / Device Encryption Check:'
    Write-Host ('      - System Drive (' + $env:SystemDrive + ')      : ' + $bl.Detail) -ForegroundColor $(if ($bl.Active) {'Yellow'} elseif ($bl.State -eq 'OffOrSuspended') {'Green'} else {'Yellow'})
    if ($bl.Active) {
        Write-Host ('      - Recovery Protector   : ' + $recText) -ForegroundColor $(if ($bl.HasRecoveryPassword -eq $true) {'Cyan'} else {'Red'})
    }

    Show-SbAuditVerdictAndWarnings -BlockerFound $blockerFound -Certs $certs -Servicing $servicing -AvList $avList -BitLocker $bl -RecText $recText -ActionItems $actionItems -Advisories $advisories
}
