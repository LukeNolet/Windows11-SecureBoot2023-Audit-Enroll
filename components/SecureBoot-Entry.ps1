# ============================================================================
# Component : SecureBoot-Entry
# Version   : 4.1.0
# Requires  : Windows PowerShell 5.1, Set-StrictMode 2.0 safe
# Depends on: every other component embedded in the launcher
# Purpose   : One entry point for all four Secure Boot launchers. It sets the
#             track, opens the log, applies the session guards, starts the
#             running indicator, checks free memory, runs the audit or the
#             enrollment, and always restores the console in a finally block.
#               Invoke-SbTool -Track Main|Compat -Kind Check|Update|Legacy
# Exit code : returned in $global:TOOLKIT_EXIT_CODE for the launcher.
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
    $env:LOG_FILE = [string](Initialize-ToolkitLog -PreferredDir $env:SCRIPT_DIR -Prefix $prefix -FallbackFolderName 'SecureBoot2023-Logs')
    $result = 'Completed'
    try {
        $null = Enter-ToolkitSessionGuards -AllowScroll ($env:TOOLKIT_ALLOW_SCROLL -eq '1') -NonInteractive $nonInteractive
        $activityName = switch ($Kind) { 'Check' { 'Secure Boot 2023 audit' } 'Update' { 'Secure Boot 2023 enrollment' } default { 'Legacy BIOS to UEFI readiness check' } }
        $steps = if ($Kind -eq 'Legacy') { 4 } else { 0 }
        Start-ToolkitActivity -Name $activityName -TotalSteps $steps
        $null = Test-ToolkitFreeMemory -MinimumMB 256 -RecommendedMB 512 -Purpose $activityName
        switch ($Kind) {
            'Check'  { Invoke-SecureBootAudit }
            'Update' { Invoke-SecureBootEnrollment }
            default  { Invoke-LegacyBiosReadiness }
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
