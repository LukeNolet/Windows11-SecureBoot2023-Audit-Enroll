# ============================================================================
# File      : tests/Invoke-PesterTests.ps1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Pester 5.3 or later
# Purpose   : Runs every tests\*.Tests.ps1 file with Pester 5 and exits with the
#             number of failed tests (0 = all passed). The tests load the
#             components\ files directly and mock everything that would touch
#             the PC, so they never change the machine they run on.
# Usage     : powershell -NoProfile -ExecutionPolicy Bypass -File tests\Invoke-PesterTests.ps1
#             pwsh       -NoProfile -File tests/Invoke-PesterTests.ps1
#             A 32-bit Windows PowerShell finds Pester in the 64-bit
#             "Program Files\WindowsPowerShell\Modules" folder as well.
# ============================================================================
param([string]$TestPath = $PSScriptRoot)
$ErrorActionPreference = 'Stop'

function Find-Pester5 {
    $mods = @(Get-Module -ListAvailable -Name Pester | Where-Object { $_.Version -ge [version]'5.3.0' } | Sort-Object Version -Descending)
    if ($mods.Count -gt 0) { return $mods[0].Path }
    $roots = @()
    if ($env:ProgramW6432) { $roots += (Join-Path $env:ProgramW6432 'WindowsPowerShell\Modules\Pester') }
    if ($env:ProgramFiles) { $roots += (Join-Path $env:ProgramFiles 'WindowsPowerShell\Modules\Pester') }
    foreach ($r in $roots) {
        if (-not (Test-Path -LiteralPath $r)) { continue }
        $vers = @(Get-ChildItem -LiteralPath $r -Directory | Where-Object { $_.Name -match '^\d+(\.\d+)+$' -and [version]$_.Name -ge [version]'5.3.0' } | Sort-Object { [version]$_.Name } -Descending)
        if ($vers.Count -gt 0) { return (Join-Path $vers[0].FullName 'Pester.psd1') }
    }
    return $null
}

$pester = Find-Pester5
if (-not $pester) {
    Write-Host 'Pester 5.3 or later not found; installing it for the current user.'
    Install-Module -Name Pester -MinimumVersion 5.3.0 -Scope CurrentUser -Force -SkipPublisherCheck -AllowClobber
    $pester = Find-Pester5
}
if (-not $pester) { Write-Host '[FAIL] Pester 5 is not available.' -ForegroundColor Red; exit 1 }
Import-Module $pester -Force
Write-Host ('Pester ' + (Get-Module Pester).Version + ' on PowerShell ' + $PSVersionTable.PSVersion + ' (' + $(if ([Environment]::Is64BitProcess) { '64-bit' } else { '32-bit' }) + ')')

$cfg = New-PesterConfiguration
$cfg.Run.Path = $TestPath
$cfg.Run.PassThru = $true
$cfg.Output.Verbosity = 'Detailed'
$result = Invoke-Pester -Configuration $cfg
if ($result.FailedCount -gt 0 -or $result.FailedBlocksCount -gt 0 -or $result.FailedContainersCount -gt 0) {
    exit ([Math]::Max(1, $result.FailedCount))
}
exit 0
