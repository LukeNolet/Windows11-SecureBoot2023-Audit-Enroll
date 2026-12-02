# ============================================================================
# Component : SecureBoot-Entry
# Version   : 4.4.0
# Requires  : Windows PowerShell 5.1, Set-StrictMode 2.0 safe
# Depends on: every other component embedded in the launcher
# Purpose   : Entry points.
#               Invoke-SbTool -Track Main|Compat -Kind Check|Update|Legacy
#                   The standalone session for all five launchers: sets the track,
#                   opens the log, applies the session guards, runs the dependency
#                   check, starts the running indicator, checks free memory, runs the
#                   audit, the enrollment or the Legacy BIOS check, and always
#                   restores the console in a finally block. Exit code in
#                   $global:TOOLKIT_EXIT_CODE for the launcher.
#               Invoke-SbChecks
#                   Host entry: the read-only audit only, with the track chosen from
#                   the Windows build, no log, guards, prompts or exit. Returns Tool,
#                   ExitCode, Result and Track, so Event Viewer or an all-in-one
#                   script can run the Secure Boot audit inside its own session.
# ============================================================================
Set-StrictMode -Version 2.0

function Invoke-SbTool {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('Main', 'Compat')]
        [string]$Track,
        [Parameter(Mandatory = $true)]
        [ValidateSet('Check', 'Update', 'Legacy')]
        [string]$Kind
    )
    $global:ProgressPreference = 'SilentlyContinue'
    $VerbosePreference = 'SilentlyContinue'
    Initialize-SbTrack -Track $Track
    $nonInteractive = ($env:TOOLKIT_NONINTERACTIVE -eq '1')
    $prefix = switch ($Kind) { 'Check' { 'SecureBoot2023-Check' } 'Update' { 'SecureBoot2023-Update' } default { 'LegacyBios-UefiReadiness' } }
    $env:LOG_FILE = [string](Initialize-ToolkitLog -PreferredDir $env:SCRIPT_DIR -Prefix $prefix)
    $result = 'Completed'
    try {
        $null = Enter-ToolkitSessionGuards -AllowScroll ($env:TOOLKIT_ALLOW_SCROLL -eq '1') -NonInteractive $nonInteractive
        $activityName = switch ($Kind) { 'Check' { 'Secure Boot 2023 audit' } 'Update' { 'Secure Boot 2023 enrollment' } default { 'Legacy BIOS to UEFI readiness check' } }
        $steps = if ($Kind -eq 'Legacy') { 4 } else { 0 }
        Start-ToolkitActivity -Name $activityName -TotalSteps $steps
        $null = Test-ToolkitFreeMemory -MinimumMB 256 -RecommendedMB 512 -Purpose $activityName

        # Dependency check (shared Toolkit-DependencyCheck). The Main / Compat track check
        # stays in the audit and enrollment (exit code 11 names the right script).
        $req = @('Get-CimInstance')
        if ($Kind -eq 'Update') { $req += @('Get-ScheduledTask', 'Start-ScheduledTask') }
        $dep = Test-ToolkitDependencies -ToolName $activityName -MinimumBuild 10240 -Admin 'Required' `
            -Commands $req `
            -OptionalCommands @('Confirm-SecureBootUEFI', 'Get-SecureBootUEFI', 'Get-Tpm', 'Get-BitLockerVolume', 'Get-ScheduledTask')
        Write-ToolkitDependencyReport -Result $dep
        if (-not $dep.Ok) {
            Write-Host '[ERROR] This PC cannot run the tool. Follow the Action lines above. Nothing was changed.' -ForegroundColor Red
            $script:ExitCode = 1
            $result = 'Failed'
            return
        }
        switch ($Kind) {
            'Check'  { Invoke-SbAudit }
            'Update' { Invoke-SbEnrollment }
            default  { Invoke-SbLegacyBiosReadiness }
        }
        if ($script:ExitCode -eq 6) { $result = 'Cancelled' }
        elseif ($script:ExitCode -eq 1) { $result = 'Failed' }
    } catch {
        Write-Host ('[ERROR] ' + $_.Exception.Message) -ForegroundColor Red
        $script:ExitCode = 1
        $result = 'Failed'
    } finally {
        Stop-ToolkitActivity -Result $result
        Stop-ToolkitLog -ExitCode $script:ExitCode
        Exit-ToolkitSessionGuards
        if (-not $nonInteractive) {
            Wait-ToolkitExitKey -PausedFlagPath $env:TOOLKIT_PAUSED_FLAG
        }
    }
    $global:TOOLKIT_EXIT_CODE = $script:ExitCode
}

function Invoke-SbChecks {
    # Host entry: the read-only Secure Boot 2023 audit inside the caller's session.
    $build = 0
    try { $build = [int](Get-ToolkitOsInfo).Build } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-SbChecks: ' + $_.Exception.Message) } }
    $track = 'Compat'
    if ($build -ge 26200) { $track = 'Main' }
    Initialize-SbTrack -Track $track
    $script:ExitCode = 0
    $result = 'Completed'
    try {
        Invoke-SbAudit
        if ($script:ExitCode -eq 1) { $result = 'Failed' }
    } catch {
        Write-Host ('[ERROR] Secure Boot audit: ' + $_.Exception.Message) -ForegroundColor Red
        $script:ExitCode = 1
        $result = 'Failed'
    }
    return [PSCustomObject]@{ Tool = 'SecureBoot'; ExitCode = $script:ExitCode; Result = $result; Track = $track }
}
