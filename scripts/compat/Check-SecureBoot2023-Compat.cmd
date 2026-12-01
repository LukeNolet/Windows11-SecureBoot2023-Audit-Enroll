@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: Version : 3.1.0
:: Target : Windows 10 (1507-22H2 / LTSC / ESU) & Windows 11 (21H2-24H2) [Builds 10240-26199]
:: Role   : UEFI Secure Boot 2023 Readiness Audit (Read-Only Compatibility Standalone)
:: Runtime: Windows PowerShell 5.1 only (TOOL_PS5_ONLY=1)
:: Help   : Check-SecureBoot2023-Compat.cmd /?
:: ---- TOOL CONFIG (read by the shared launcher block below) ---------------
set "TOOL_NAME=Secure Boot 2023 Readiness Audit - Compat, Windows 10 and Windows 11 up to 24H2"
set "TOOL_VERSION=3.1.0"
set "TOOL_TITLE=Windows 10/11 (<=24H2) Secure Boot 2023 Audit (v3.1.0)"
set "TOOL_ADMIN_REASON=Administrator privileges are required to inspect UEFI NVRAM, BitLocker / Device"
set "TOOL_ADMIN_REASON2=Encryption, TPM, and system event logs."
set "TOOL_UAC_DEFAULT=N"
set "TOOL_SWITCHES="
set "TOOL_ALLOW_POSITIONAL=0"
set "TOOL_PS5_ONLY=1"
set "TOOL_DEFAULT_EXIT=0"
:: >>> LAUNCHER v1 - shared toolkit launcher. Do not edit by hand.
:: Source: github.com/LukeNolet/Powershell-sub-components- launcher/launcher-block.cmd
:: Sync  : node tools/sync-launcher.mjs <file.cmd>   Check: node tools/verify-toolkit.mjs
:: ----------------------------------------------------------------------------
:: Inputs (set above this block): TOOL_NAME TOOL_VERSION TOOL_TITLE
::   TOOL_ADMIN_REASON TOOL_ADMIN_REASON2 TOOL_UAC_DEFAULT(Y/N) TOOL_SWITCHES
::   TOOL_ALLOW_POSITIONAL(0/1) TOOL_PS5_ONLY(0/1) TOOL_DEFAULT_EXIT(0/1)
:: Exit codes: 0 OK or warnings only | 1 script error, not admin, cancelled
::             2 blocked or critical finding | 3+ tool-specific (see README)
:: ----------------------------------------------------------------------------
set "SCRIPT_PATH=%~f0"
set "SCRIPT_DIR=%~dp0"
set "SYS_DIR=%SystemRoot%\System32"
if defined PROCESSOR_ARCHITEW6432 if exist "%SystemRoot%\Sysnative\cmd.exe" set "SYS_DIR=%SystemRoot%\Sysnative"
set "PS5_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"
set "PF64=%ProgramFiles%"
if defined ProgramW6432 set "PF64=%ProgramW6432%"
if not defined TOOL_UAC_DEFAULT set "TOOL_UAC_DEFAULT=Y"
if not defined TOOL_DEFAULT_EXIT set "TOOL_DEFAULT_EXIT=0"
set "TOOLKIT_LAUNCHER_VERSION=1"
set "TOOLKIT_FORCE_PS5=0"
set "TOOLKIT_NONINTERACTIVE=0"
set "TOOLKIT_SKIP_WT_PROMPT=0"
set "TOOLKIT_NO_LOG=0"
set "TOOLKIT_ALLOW_SCROLL=0"
set "TOOLKIT_TOOL_ARGS="
set "TOOLKIT_POSITIONAL1="
set "TOOLKIT_POSITIONAL_REST="
for %%S in (%TOOL_SWITCHES%) do set "TOOLKIT_SW_%%S="
set "TOOLKIT_PAUSED_FLAG=%TEMP%\tk_paused_%RANDOM%%RANDOM%_%RANDOM%.tmp"
set "TOOLKIT_REPLAY_FILE=%TEMP%\tk_replay_%RANDOM%%RANDOM%_%RANDOM%.txt"
if exist "%TOOLKIT_PAUSED_FLAG%" del /f /q "%TOOLKIT_PAUSED_FLAG%" >nul 2>&1
if exist "%TOOLKIT_REPLAY_FILE%" del /f /q "%TOOLKIT_REPLAY_FILE%" >nul 2>&1

:TK_PARSE
if "%~1"=="" goto TK_PARSE_DONE
set "TK_ARG=%~1"
if /I "%~1"=="/?" goto TK_HELP
if /I "%~1"=="-?" goto TK_HELP
if /I "%~1"=="/Help" goto TK_HELP
if /I "%~1"=="-Help" goto TK_HELP
if /I "%~1"=="/ForcePS5" (set "TOOLKIT_FORCE_PS5=1" & shift & goto TK_PARSE)
if /I "%~1"=="-ForcePS5" (set "TOOLKIT_FORCE_PS5=1" & shift & goto TK_PARSE)
if /I "%~1"=="/NonInteractive" (set "TOOLKIT_NONINTERACTIVE=1" & shift & goto TK_PARSE)
if /I "%~1"=="-NonInteractive" (set "TOOLKIT_NONINTERACTIVE=1" & shift & goto TK_PARSE)
if /I "%~1"=="/NoWT" (set "TOOLKIT_SKIP_WT_PROMPT=1" & shift & goto TK_PARSE)
if /I "%~1"=="-NoWT" (set "TOOLKIT_SKIP_WT_PROMPT=1" & shift & goto TK_PARSE)
if /I "%~1"=="/NoLog" (set "TOOLKIT_NO_LOG=1" & shift & goto TK_PARSE)
if /I "%~1"=="-NoLog" (set "TOOLKIT_NO_LOG=1" & shift & goto TK_PARSE)
if /I "%~1"=="/AllowScroll" (set "TOOLKIT_ALLOW_SCROLL=1" & shift & goto TK_PARSE)
if /I "%~1"=="-AllowScroll" (set "TOOLKIT_ALLOW_SCROLL=1" & shift & goto TK_PARSE)
if /I "%~1"=="/NoScroll" (shift & goto TK_PARSE)
if /I "%~1"=="-NoScroll" (shift & goto TK_PARSE)
set "TK_HIT="
for %%S in (%TOOL_SWITCHES%) do if /I "%~1"=="/%%S" set "TK_HIT=%%S"
for %%S in (%TOOL_SWITCHES%) do if /I "%~1"=="-%%S" set "TK_HIT=%%S"
if defined TK_HIT set "TOOLKIT_SW_%TK_HIT%=1"
if defined TK_HIT set "TOOLKIT_TOOL_ARGS=%TOOLKIT_TOOL_ARGS% /%TK_HIT%"
if defined TK_HIT (shift & goto TK_PARSE)
if "%TK_ARG:~0,1%"=="/" goto TK_UNKNOWN
if "%TK_ARG:~0,1%"=="-" goto TK_UNKNOWN
if not "%TOOL_ALLOW_POSITIONAL%"=="1" goto TK_UNKNOWN
set "TOOLKIT_POSITIONAL1=%~f1"
shift
:TK_POS_LOOP
if "%~1"=="" goto TK_PARSE_DONE
set "TOOLKIT_POSITIONAL_REST=%TOOLKIT_POSITIONAL_REST% %1"
shift
goto TK_POS_LOOP
:TK_UNKNOWN
echo [WARN] Unknown argument ignored: %1   ^(run with /? for the list^)
shift
goto TK_PARSE

:TK_HELP
echo %TOOL_NAME% v%TOOL_VERSION%
echo.
echo Usage: "%~nx0" [standard switches] [tool switches]
echo.
echo Standard switches (all toolkit scripts):
echo   /ForcePS5        Use Windows PowerShell 5.1 even if PowerShell 7 is installed
echo   /NonInteractive  No prompts or pauses; abort instead of asking for UAC
echo   /NoWT            Stay in this console; do not reopen in Windows Terminal
echo   /NoLog           Do not write a log file
echo   /AllowScroll     Keep normal scrollback during the run (no-scroll screen off)
echo(  /?               Show this help
echo.
if defined TOOL_SWITCHES echo Tool switches: %TOOL_SWITCHES%  (prefix each with /)
if defined TOOL_SWITCHES echo.
echo Exit codes: 0 OK or warnings only, 1 error / not admin / cancelled,
echo             2 blocked or critical finding, 3+ tool-specific (see README).
exit /b 0

:TK_PARSE_DONE
set "TK_ARG="
set "TK_HIT="
set "PS_EXE=%PS5_EXE%"
set "TOOLKIT_PS_ENGINE=WindowsPowerShell5.1"
if "%TOOL_PS5_ONLY%"=="1" set "TOOLKIT_FORCE_PS5=1"
if not "%TOOLKIT_FORCE_PS5%"=="1" if exist "%PF64%\PowerShell\7\pwsh.exe" set "TOOLKIT_PS_ENGINE=PowerShell7"
if "%TOOLKIT_PS_ENGINE%"=="PowerShell7" set "PS_EXE=%PF64%\PowerShell\7\pwsh.exe"
set "TK_FWD="
if "%TOOLKIT_FORCE_PS5%"=="1" set "TK_FWD=%TK_FWD% /ForcePS5"
if "%TOOLKIT_NO_LOG%"=="1" set "TK_FWD=%TK_FWD% /NoLog"
if "%TOOLKIT_ALLOW_SCROLL%"=="1" set "TK_FWD=%TK_FWD% /AllowScroll"
set "TK_FWD=%TK_FWD%%TOOLKIT_TOOL_ARGS%"

:: Lock PATH and working directory to System32 (no CWD / PATH binary hijacking)
set "PATH=%SYS_DIR%;%SystemRoot%\System32;%SystemRoot%;%SystemRoot%\System32\Wbem;%SystemRoot%\System32\WindowsPowerShell\v1.0"
cd /d "%SystemRoot%\System32" >nul 2>&1

if not exist "%PS5_EXE%" (
    echo [ERROR] Windows PowerShell was not found at: %PS5_EXE%
    if not "%TOOLKIT_NONINTERACTIVE%"=="1" pause
    exit /b 1
)

:: 1. ADMINISTRATOR CHECK (fltmc, then High / System integrity SID)
set "IS_ADMIN=0"
"%SYS_DIR%\fltmc.exe" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto TK_ADMIN_OK
"%SYS_DIR%\whoami.exe" /groups 2>nul | "%SYS_DIR%\findstr.exe" /C:"S-1-16-12288" /C:"S-1-16-16384" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto TK_ADMIN_OK

echo [WARNING] This script was NOT launched as Administrator.
if defined TOOL_ADMIN_REASON echo           %TOOL_ADMIN_REASON%
if defined TOOL_ADMIN_REASON2 echo           %TOOL_ADMIN_REASON2%
echo.
if "%TOOLKIT_NONINTERACTIVE%"=="1" (
    echo [ABORTED] Non-interactive session lacks Administrator privileges.
    exit /b 1
)
if /I "%TOOL_UAC_DEFAULT%"=="N" (
    "%SYS_DIR%\choice.exe" /C YN /T 60 /D N /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (Defaults to No in 60s): "
) else (
    "%SYS_DIR%\choice.exe" /C YN /T 60 /D Y /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (Defaults to Yes in 60s): "
)
if not "%ERRORLEVEL%"=="1" (
    echo.
    echo [ABORTED] Elevation declined or timed out. Right-click the script and
    echo           select "Run as administrator" ^(or launch from an elevated prompt^).
    pause
    exit /b 1
)
:: Inline elevation of signed System32\cmd.exe: no temp files, args passed via env
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; $sp = $env:SCRIPT_PATH; if ([string]::IsNullOrWhiteSpace($sp) -or -not (Test-Path -LiteralPath $sp) -or $sp.IndexOf([char]34) -ge 0) { exit 1 }; $q = [char]34; $inner = $q + $sp + $q + $env:TK_FWD;" ^
  "if ($env:TOOLKIT_SKIP_WT_PROMPT -eq '1') { $inner += ' /NoWT' }; if (-not [string]::IsNullOrEmpty($env:TOOLKIT_POSITIONAL1)) { $inner += ' ' + $q + $env:TOOLKIT_POSITIONAL1 + $q + $env:TOOLKIT_POSITIONAL_REST };" ^
  "$cmdExe = Join-Path ([Environment]::SystemDirectory) 'cmd.exe';" ^
  "try { Start-Process -FilePath $cmdExe -ArgumentList ('/d /c ' + $q + $inner + $q) -WorkingDirectory ([Environment]::SystemDirectory) -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
if not "%ERRORLEVEL%"=="0" (
    echo [ERROR] UAC elevation was cancelled, unavailable, or failed.
    pause
    exit /b 1
)
exit /b 0

:TK_ADMIN_OK
:: 2. WINDOWS TERMINAL HANDOFF (keeps elevation; /NoWT or /NonInteractive skip it)
if defined WT_SESSION goto TK_WT_DONE
if "%TOOLKIT_SKIP_WT_PROMPT%"=="1" goto TK_WT_DONE
if "%TOOLKIT_NONINTERACTIVE%"=="1" goto TK_WT_DONE
set "TK_WT_EXE="
if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe" set "TK_WT_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe"
if not defined TK_WT_EXE if exist "%PF64%\Windows Terminal\wt.exe" set "TK_WT_EXE=%PF64%\Windows Terminal\wt.exe"
if not defined TK_WT_EXE if exist "%LOCALAPPDATA%\Programs\Windows Terminal\wt.exe" set "TK_WT_EXE=%LOCALAPPDATA%\Programs\Windows Terminal\wt.exe"
if not defined TK_WT_EXE goto TK_WT_DONE
:: Always System32\cmd.exe inside 64-bit wt.exe, '--' separator, refuse wt/cmd metacharacters
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; $sp = $env:SCRIPT_PATH; $tt = [string]$env:TOOL_TITLE; $rest = [string]$env:TK_FWD + ' ' + [string]$env:TOOLKIT_POSITIONAL1 + [string]$env:TOOLKIT_POSITIONAL_REST;" ^
  "if ([string]::IsNullOrWhiteSpace($sp) -or -not (Test-Path -LiteralPath $sp) -or $sp -match '[;\x5E&|<>\x25!\x22]' -or $rest -match '[;\x5E&|<>\x25!]' -or $tt -match '[;\x22]') { exit 2 }; $q = [char]34;" ^
  "$a = ' /NoWT' + $env:TK_FWD; if (-not [string]::IsNullOrEmpty($env:TOOLKIT_POSITIONAL1)) { $a += ' ' + $q + $env:TOOLKIT_POSITIONAL1 + $q + $env:TOOLKIT_POSITIONAL_REST };" ^
  "if ([string]::IsNullOrWhiteSpace($tt)) { $tt = 'Toolkit' }; $cmdExe = Join-Path ([Environment]::SystemDirectory) 'cmd.exe';" ^
  "$argStr = '-w new new-tab --title ' + $q + $tt + $q + ' -- ' + $q + $cmdExe + $q + ' /d /c call ' + $q + $sp + $q + $a;" ^
  "try { Start-Process -FilePath $env:TK_WT_EXE -ArgumentList $argStr -WorkingDirectory ([Environment]::SystemDirectory) -ErrorAction Stop } catch { exit 3 }" >nul 2>&1
if "%ERRORLEVEL%"=="0" exit /b 0
echo [INFO] Unable to launch Windows Terminal; continuing in the current console.

:TK_WT_DONE
:: 3. TOOL ADAPTER (maps TOOLKIT_* to the payload's own names), then the payload
call :TOOL_ADAPTER
if not exist "%PS_EXE%" set "PS_EXE=%PS5_EXE%"
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "$global:TOOLKIT_EXIT_CODE = $null; try { if (-not [string]::IsNullOrWhiteSpace($env:TOOL_TITLE)) { $Host.UI.RawUI.WindowTitle = $env:TOOL_TITLE } } catch {}; $p = $env:SCRIPT_PATH;" ^
  "$lines = [System.IO.File]::ReadAllLines($p, [System.Text.Encoding]::ASCII); $m = '#' + '===PS1_START==='; $idx = [Array]::IndexOf($lines, $m);" ^
  "if ($idx -lt 0) { [Console]::Error.WriteLine('[ERROR] Embedded payload marker not found.'); exit 1 }; $code = ($lines[($idx + 1)..($lines.Length - 1)] -join [Environment]::NewLine);" ^
  "try { & ([ScriptBlock]::Create($code)) } catch { Write-Host ('[ERROR] ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }; if ($null -ne $global:TOOLKIT_EXIT_CODE) { exit [int]$global:TOOLKIT_EXIT_CODE };" ^
  "exit [int]$env:TOOL_DEFAULT_EXIT"
set "PS_EXIT=%ERRORLEVEL%"

:: 4. SAFETY NET: PowerShell ended while the no-scroll screen was still active
:: (crash or forced exit). Leave the alternate buffer, then replay the output
:: into the normal buffer so it can be scrolled and copied.
if not exist "%TOOLKIT_REPLAY_FILE%" goto TK_REPLAY_DONE
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { [Console]::Write([string][char]27 + '[?1049l') } catch {}"
echo.
echo [INFO] The run ended before the screen was restored. Its output is repeated
echo        below so you can scroll back and copy it.
echo ----------------------------------------------------------------------------
type "%TOOLKIT_REPLAY_FILE%"
echo ----------------------------------------------------------------------------
del /f /q "%TOOLKIT_REPLAY_FILE%" >nul 2>&1
:TK_REPLAY_DONE

if not "%PS_EXIT%"=="0" (
    echo.
    echo [WARN] Script exited with code %PS_EXIT%.
)
if exist "%TOOLKIT_PAUSED_FLAG%" (
    del /f /q "%TOOLKIT_PAUSED_FLAG%" >nul 2>&1
) else (
    if not "%TOOLKIT_NONINTERACTIVE%"=="1" (
        echo.
        echo Press any key to close this window...
        pause >nul
    )
)
exit /b %PS_EXIT%
:: <<< LAUNCHER v1

:TOOL_ADAPTER
:: Map the shared TOOLKIT_* variables to the names this payload reads.
:: Secure Boot payloads read SCRIPT_PATH only; nothing to map.
goto :eof

#===PS1_START===
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$VerbosePreference = 'SilentlyContinue'
$global:ProgressPreference = 'SilentlyContinue'

# ============================================================================
#  SESSION-ONLY CONSOLE SAFETY (ZERO REGISTRY / POWER-PLAN MODIFICATIONS)
# ============================================================================
if (-not ('SBCheckCompatNative.ConsoleGuard' -as [type])) {
    $consoleGuardCs = @'
using System;
using System.Runtime.InteropServices;
namespace SBCheckCompatNative {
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
$script:ExitCode = 0

function Set-TerminalProgress {
    param(
        [int]$State,
        [int]$Percent = 0
    )
    if (-not $script:IsWindowsTerminal) { return }
    try {
        [Console]::Write(([char]27) + ']9;4;' + $State + ';' + $Percent + ([char]7))
    } catch { }
}

function Wait-ExitConfirmation {
    try {
        if ([Console]::IsInputRedirected) { return }
    } catch { return }

    Write-Host ''
    Write-Host '----------------------------------------------------------------------------' -ForegroundColor DarkGray
    Write-Host 'Press ENTER (or ESC) to close this window...' -ForegroundColor White -NoNewline
    try {
        Start-Sleep -Milliseconds 250
        while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
        while ($true) {
            $key = [Console]::ReadKey($true)
            if ($key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Escape) { break }
        }
        Write-Host ''
    } catch {
        try { Read-Host '' | Out-Null } catch { }
    }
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
        default      { return 'UNMAPPED ERROR: Check Event Viewer -> System (Source: Microsoft-Windows-TPM-WMI, Event IDs 1032, 1795, 1796, 1801-1803).' }
    }
}

function Get-WindowsOsInfoCompat {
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
    # Layer 1: Official SecureBoot PowerShell cmdlet
    try {
        $enabled = Confirm-SecureBootUEFI
        return New-Object PSObject -Property @{ Supported = $true; Enabled = [bool]$enabled; Source = 'Confirm-SecureBootUEFI' }
    } catch { }

    # Layer 2: Kernel SecureBoot\State & PEFirmwareType registry fallback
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
        $schExe = Join-Path ([Environment]::SystemDirectory) 'schtasks.exe'
        if (Test-Path -LiteralPath $schExe) {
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
        $bde = (& $bdeExe -status $Drive 2>&1 | Out-String)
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

function Get-BitLockerStatusCompat {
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

function Show-TpmReadinessCompat {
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
    } catch { }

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

function Show-CertInventory {
    param($Certs)
    Write-Host '[4/8] Enrolled UEFI DB Certificates (Boot & Option ROM Trust):'
    Write-Host ('      - 2011 OS Cert    (Microsoft Windows Production PCA 2011) : ' + $(if ($Certs.Has2011) {'PRESENT (expires Oct 2026)'} else {'ABSENT'})) -ForegroundColor $(if ($Certs.Has2011) {'Green'} else {'Gray'})
    Write-Host ('      - 2023 OS Cert    (Windows UEFI CA 2023)                  : ' + $(if ($Certs.Has2023) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($Certs.Has2023) {'Green'} else {'Yellow'})
    Write-Host ('      - 2011 3P/OptROM  (Microsoft Corporation UEFI CA 2011)    : ' + $(if ($Certs.Has3p2011) {'PRESENT (expires Jun 2026)'} else {'NOT PRESENT (3P CA optional)'})) -ForegroundColor $(if ($Certs.Has3p2011) {'Cyan'} else {'DarkGray'})
    Write-Host ('      - 2023 3P UEFI CA (Microsoft UEFI CA 2023)                : ' + $(if ($Certs.Has3p2023) {'PRESENT'} elseif ($Certs.Has3p2011) {'MISSING'} else {'N/A (no 2011 3P CA)'})) -ForegroundColor $(if ($Certs.Has3p2023) {'Green'} elseif ($Certs.Has3p2011) {'Yellow'} else {'DarkGray'})
    Write-Host ('      - 2023 Option ROM (Microsoft Option ROM UEFI CA 2023)     : ' + $(if ($Certs.HasOptRom2023) {'PRESENT'} elseif ($Certs.Has3p2011) {'MISSING'} else {'N/A (no 2011 3P CA)'})) -ForegroundColor $(if ($Certs.HasOptRom2023) {'Green'} elseif ($Certs.Has3p2011) {'Yellow'} else {'DarkGray'})

    Set-TerminalProgress -State 1 -Percent 60
    if (-not $Certs.KekQueried) {
        Write-Host '[5/8] Enrolled UEFI KEK Certificates: Unable to query KEK variable' -ForegroundColor Yellow
        return
    }
    Write-Host '[5/8] Enrolled UEFI KEK Certificates (Update Authority):'
    Write-Host ('      - 2011 KEK        (Microsoft Corporation KEK CA 2011)     : ' + $(if ($Certs.Kek2011) {'PRESENT (expires Jun 2026)'} else {'ABSENT'})) -ForegroundColor $(if ($Certs.Kek2011) {'Green'} else {'Gray'})
    Write-Host ('      - 2023 KEK        (Microsoft Corporation KEK 2K CA 2023)  : ' + $(if ($Certs.Kek2023) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($Certs.Kek2023) {'Green'} else {'Yellow'})
}

function Invoke-ServicingAndEventAuditCompat {
    param(
        $Certs,
        [System.Collections.Generic.List[string]]$ActionItems,
        [System.Collections.Generic.List[string]]$Advisories
    )
    $sbPath   = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'
    $servPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing'
    $attrPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing\DeviceAttributes'

    $availU32    = ConvertTo-UInt32Safe -Value (Get-RegValueSafe -Path $sbPath   -Name 'AvailableUpdates')
    $optOut      = Get-RegValueSafe -Path $sbPath   -Name 'HighConfidenceOptOut'
    $muOptIn     = Get-RegValueSafe -Path $sbPath   -Name 'MicrosoftUpdateManagedOptIn'
    $availPolU32 = ConvertTo-UInt32Safe -Value (Get-RegValueSafe -Path $servPath -Name 'AvailableUpdatesPolicy')
    $bucketConf  = Get-RegValueSafe -Path $servPath -Name 'BucketConfidenceLevel'
    $bucketId    = Get-RegValueSafe -Path $servPath -Name 'BucketId'
    $status      = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023Status'
    $capable     = Get-RegValueSafe -Path $servPath -Name 'WindowsUEFICA2023Capable'
    $errU32      = ConvertTo-UInt32Safe -Value (Get-RegValueSafe -Path $servPath -Name 'UEFICA2023Error')
    $errEvent    = Get-RegValueSafe -Path $servPath -Name 'UEFICA2023ErrorEvent'

    $fwVer  = [string](Get-RegValueSafe -Path $attrPath -Name 'FirmwareVersion')
    $fwDate = [string](Get-RegValueSafe -Path $attrPath -Name 'FirmwareReleaseDate')
    if ([string]::IsNullOrEmpty($fwVer)) {
        try {
            $bios = @(Get-CimInstance -ClassName 'Win32_BIOS' -ErrorAction Stop) | Select-Object -First 1
            if ($null -ne $bios) {
                if ($bios.PSObject.Properties.Name -contains 'SMBIOSBIOSVersion') { $fwVer = [string]$bios.SMBIOSBIOSVersion }
                if ($bios.PSObject.Properties.Name -contains 'ReleaseDate' -and $null -ne $bios.ReleaseDate) { $fwDate = ([datetime]$bios.ReleaseDate).ToString('yyyy-MM-dd') }
            }
        } catch { }
    }
    if ([string]::IsNullOrEmpty($fwVer)) {
        $fwVer  = [string](Get-RegValueSafe -Path 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -Name 'BIOSVersion')
        $fwDate = [string](Get-RegValueSafe -Path 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -Name 'BIOSReleaseDate')
    }

    # Additive pending mask excludes 0x4000 (conditional modifier remains set after completion)
    $pendingAdditiveBits = ($null -ne $availU32) -and (($availU32 -band 0x1944) -ne 0)
    $revocationBits      = ($null -ne $availU32) -and (($availU32 -band 0x0682) -ne 0)
    $isStaged            = $pendingAdditiveBits -or ($status -eq 'InProgress') -or ($status -eq 'PendingReboot')

    $sbTaskInfo = Get-SecureBootTaskSafe
    $sbBins     = @(Get-ChildItem -LiteralPath (Join-Path $env:WINDIR 'System32\SecureBootUpdates') -Filter '*.bin' -ErrorAction SilentlyContinue)

    $fwInfoEvent = $null
    $fwErrEvent  = $null
    try { $fwInfoEvent = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1801, 1808 } -MaxEvents 1 -ErrorAction Stop) | Select-Object -First 1 } catch { }
    try { $fwErrEvent  = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-TPM-WMI'; Id = 1032, 1795, 1796, 1802, 1803 } -MaxEvents 1 -ErrorAction Stop) | Select-Object -First 1 } catch { }

    $bootMgrReady   = if ($null -ne $capable) { [int]$capable -ge 2 } else { ($status -eq 'Updated') }
    $fully2023Ready = $Certs.Has2023 -and $Certs.Kek2023 -and $bootMgrReady -and (-not $Certs.Needs3p2023) -and (-not $isStaged)

    $capableText = switch ($capable) {
        0 { '0 (Not yet enrolled / not capable)' }
        1 { '1 (Windows UEFI CA 2023 in DB; 2023 Boot Manager not yet active)' }
        2 { '2 (Windows UEFI CA 2023 in DB AND booting 2023-signed Boot Manager)' }
        default { if ($null -eq $capable) { 'Not Reported (older OS build or task has not run)' } else { [string]$capable } }
    }

    Write-Host '[6/8] Servicing Status, Policy, Firmware Telemetry & TPM-WMI Events:'
    if (-not [string]::IsNullOrEmpty($fwVer)) {
        $fwLabel = if (-not [string]::IsNullOrEmpty($fwDate)) { "$fwVer (Date: $fwDate)" } else { $fwVer }
        Write-Host ('      - OEM UEFI/BIOS Firmware : ' + $fwLabel) -ForegroundColor Gray
    }
    Write-Host ('      - UEFICA2023Status       : ' + $(if ($status) { $status } else { 'NotStarted / Not Reported' })) -ForegroundColor $(if ($status -eq 'Updated') {'Green'} elseif ($status -eq 'InProgress' -or $status -eq 'PendingReboot') {'Cyan'} elseif ($status -eq 'Failed') {'Red'} else {'White'})
    Write-Host ('      - WindowsUEFICA2023Cap.  : ' + $capableText) -ForegroundColor $(if ($capable -eq 2) {'Green'} elseif ($capable -eq 1) {'Cyan'} else {'Yellow'})
    Write-Host ('      - AvailableUpdates       : ' + $(if ($null -ne $availU32) { ('0x{0:X4}' -f $availU32) + ' [' + (Format-AvailableUpdatesFlags -Mask $availU32) + ']' } else { 'Not Set' }))
    if ($null -ne $availPolU32) {
        Write-Host ('      - AvailableUpdatesPolicy : ' + ('0x{0:X4}' -f $availPolU32) + ' [' + (Format-AvailableUpdatesFlags -Mask $availPolU32) + ']') -ForegroundColor Cyan
    }
    if ($revocationBits) {
        Write-Host '      - [!] DBX REVOCATION BIT : Irreversible revocation/anti-rollback flag detected in AvailableUpdates!' -ForegroundColor Red
        $Advisories.Add('DBX/SBAT/SVN revocation flag is staged in AvailableUpdates. Confirm Windows UEFI CA 2023 is enrolled and recovery/boot media is rebuilt before rebooting.')
    }
    if ($optOut -eq 1) {
        Write-Host '      - HighConfidenceOptOut   : 1 (Automatic Windows Update deployment opted out by policy)' -ForegroundColor Yellow
    } else {
        Write-Host '      - HighConfidenceOptOut   : Not Set / Allowed (0)' -ForegroundColor Green
    }
    if ($null -ne $muOptIn) {
        Write-Host ('      - MicrosoftUpdateManaged : ' + $muOptIn) -ForegroundColor Gray
    }
    if (-not [string]::IsNullOrEmpty([string]$bucketConf)) {
        $bSuffix = if (-not [string]::IsNullOrEmpty([string]$bucketId)) { " (BucketId: $bucketId)" } else { '' }
        Write-Host ('      - CFR Bucket Confidence  : ' + $bucketConf + $bSuffix) -ForegroundColor Gray
    }
    if ($sbTaskInfo.Exists) {
        Write-Host ('      - Secure-Boot-Update Task: ' + $sbTaskInfo.State + ' | Payloads: ' + $sbBins.Count + ' .bin file(s)') -ForegroundColor $(if (-not $sbTaskInfo.Disabled -and $sbBins.Count -gt 0) {'Green'} else {'Yellow'})
    } else {
        Write-Host ('      - Secure-Boot-Update Task: NOT FOUND | Payloads: ' + $sbBins.Count + ' .bin file(s)') -ForegroundColor Yellow
        $Advisories.Add('The \Microsoft\Windows\PI\Secure-Boot-Update task was not found. Install current Windows Cumulative Updates (or Windows 10 ESU/LTSC updates) before running Update-SecureBoot-Compat.cmd.')
    }

    if ($null -ne $fwInfoEvent) {
        $evtNote = if ($fwInfoEvent.Id -eq 1808) { '2023 CA Update Completed' } else { '2023 CA Available / Not Yet Applied to Firmware' }
        Write-Host ('      - Latest Status Event    : TPM-WMI Event ID ' + $fwInfoEvent.Id + ' (' + $evtNote + ' at ' + $fwInfoEvent.TimeCreated + ')') -ForegroundColor $(if ($fwInfoEvent.Id -eq 1808) {'Green'} else {'Cyan'})
    }
    if ($null -ne $fwErrEvent) {
        $errNote = switch ($fwErrEvent.Id) {
            1032 { 'BitLocker configuration blocked Secure Boot update' }
            1795 { 'UEFI firmware returned an error on variable write' }
            1796 { 'Unexpected error updating Secure Boot variable' }
            1802 { 'Blocked due to known OEM firmware safeguard issue' }
            1803 { 'Required OEM PK-signed KEK update not found for this device' }
            default { 'Secure Boot update error' }
        }
        $superseded = ($null -ne $fwInfoEvent -and $fwInfoEvent.Id -eq 1808 -and $fwInfoEvent.TimeCreated -ge $fwErrEvent.TimeCreated)
        if ($superseded -or $fully2023Ready) {
            Write-Host ('      - Historical Blocker Evt : TPM-WMI Event ID ' + $fwErrEvent.Id + ' (' + $errNote + ' at ' + $fwErrEvent.TimeCreated + ' - superseded)') -ForegroundColor DarkGray
        } else {
            Write-Host ('      - Latest Blocker Event   : TPM-WMI Event ID ' + $fwErrEvent.Id + ' (' + $errNote + ' at ' + $fwErrEvent.TimeCreated + ')') -ForegroundColor Yellow
            if ($fwErrEvent.Id -eq 1032) {
                $ActionItems.Add('RESOLVE BITLOCKER BLOCK (Event ID 1032): Verify recovery key backup, then run Update-SecureBoot-Compat.cmd to suspend BitLocker (-rc 2 or -rc 0) before rebooting.')
            } else {
                $ActionItems.Add('RESOLVE FIRMWARE EVENT (Event ID ' + $fwErrEvent.Id + ' - ' + $errNote + '): Install the latest OEM BIOS/UEFI firmware update, reboot once, then run Update-SecureBoot-Compat.cmd.')
            }
        }
    }

    if ($null -ne $errU32 -and $errU32 -ne 0) {
        $hexErr      = '0x{0:X8}' -f $errU32
        $errEvSuffix = if ($null -ne $errEvent -and [int]$errEvent -ne 0) { " (Event ID $errEvent)" } else { '' }
        Write-Host ('      - Last Servicing Error   : ' + $hexErr + $errEvSuffix) -ForegroundColor Red
        Write-Host ('        Detail                 : ' + (Get-SecureBootErrorDescription -HexCode $hexErr)) -ForegroundColor Yellow
        if (-not $fully2023Ready) {
            $ActionItems.Add('RESOLVE SERVICING ERROR (' + $hexErr + $errEvSuffix + '): Previous Secure Boot update reported an error. Install latest OEM BIOS/UEFI firmware and Windows Cumulative Updates, then run Update-SecureBoot-Compat.cmd.')
        }
    }

    return New-Object PSObject -Property @{
        BootMgrReady   = $bootMgrReady
        Fully2023Ready = $fully2023Ready
        IsStaged       = $isStaged
    }
}

function Show-EndpointSecurityCompat {
    $avList = New-Object System.Collections.Generic.List[string]
    try {
        $scAv = @(Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop)
        foreach ($a in $scAv) {
            if ($null -eq $a -or -not ($a.PSObject.Properties.Name -contains 'displayName')) { continue }
            $dn = [string]$a.displayName
            if ([string]::IsNullOrEmpty($dn) -or $dn -eq 'Windows Defender' -or $dn -eq 'Microsoft Defender Antivirus') { continue }
            if (-not $avList.Contains($dn)) { $avList.Add($dn) }
        }
    } catch { }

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
    } catch { }
    if (-not $tpChecked) {
        $tpVal = Get-RegValueSafe -Path 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Features' -Name 'TamperProtection'
        $tpOn  = ($tpVal -eq 5 -or $tpVal -eq 1)
    }

    Write-Host '[7/8] Endpoint Security & Tamper Protection:'
    if ($avList.Count -gt 0) {
        Write-Host ('      - Third-Party AV/EDR   : DETECTED (' + ($avList -join ', ') + ')') -ForegroundColor Yellow
    } else {
        Write-Host '      - Third-Party AV/EDR   : None detected (or SecurityCenter2 unavailable)' -ForegroundColor Green
    }
    Write-Host ('      - Defender Tamper Prot : ' + $(if ($tpOn) {'ENABLED'} else {'Off / Not Enforced'}))
    return ,$avList
}

function Show-AuditVerdictAndWarningsCompat {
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
        Set-TerminalProgress -State 2 -Percent 100
    } elseif ($Servicing.Fully2023Ready) {
        $readyMsg = if ($Certs.Has2011) { ' FINAL VERDICT: FULLY READY - 2023 DB, KEK 2023 & 2023 Boot Manager active.' } else { ' FINAL VERDICT: FULLY READY - 2023-native Secure Boot trust chain active.' }
        Write-Host $readyMsg -ForegroundColor $(if ($Certs.Has2011) {'Green'} else {'Cyan'})
        $script:ExitCode = 0
        Set-TerminalProgress -State 1 -Percent 100
    } elseif ($Servicing.IsStaged) {
        Write-Host ' FINAL VERDICT: UPDATE STAGED - Reboot required to commit queued 2023 updates.' -ForegroundColor Cyan
        $ActionItems.Add('REBOOT TO APPLY STAGED UPDATES: Connect AC power, ensure BitLocker is suspended/off with recovery key backed up, and perform 1-2 full restarts.')
        $script:ExitCode = 20
        Set-TerminalProgress -State 4 -Percent 100
    } elseif ($Certs.Has2023) {
        Write-Host ' FINAL VERDICT: PARTIAL 2023 ENROLLMENT - DB cert present, remaining items pending.' -ForegroundColor Yellow
        $missingParts = New-Object System.Collections.Generic.List[string]
        if (-not $Certs.Kek2023)          { $missingParts.Add('KEK 2K CA 2023 (0x0004 / OEM BIOS)') }
        if (-not $Servicing.BootMgrReady) { $missingParts.Add('2023-signed Boot Manager (0x0100)') }
        if ($Certs.Needs3p2023)           { $missingParts.Add('3rd-party / Option ROM 2023 CAs (0x5800)') }
        $ActionItems.Add('COMPLETE 2023 ROLLOUT (' + ($missingParts -join ', ') + '): Run Update-SecureBoot-Compat.cmd using Mode 1 (0x5944) and check OEM BIOS updates.')
        $script:ExitCode = 10
        Set-TerminalProgress -State 4 -Percent 100
    } else {
        Write-Host ' FINAL VERDICT: ACTION NEEDED - Missing Windows UEFI CA 2023.' -ForegroundColor Yellow
        $ActionItems.Add('ENROLL 2023 SECURE BOOT CERTIFICATES: Connect AC power, confirm BitLocker recovery key backup, and run Update-SecureBoot-Compat.cmd (1-2 reboots may be required).')
        $script:ExitCode = 10
        Set-TerminalProgress -State 4 -Percent 100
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
        Write-Host '  ACTION: If Update-SecureBoot-Compat.cmd fails with Access Denied, temporarily' -ForegroundColor Gray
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
    Write-Host '  2. Run Update-SecureBoot-Compat.cmd (it prompts to suspend BitLocker across' -ForegroundColor White
    Write-Host '     reboots before staging Secure Boot certificate updates).' -ForegroundColor White
    Write-Host ''
    Write-Host '  WHY THIS MATTERS:' -ForegroundColor Red
    Write-Host '  - Updating UEFI DB/KEK or Boot Manager changes TPM PCR[7] measurements.' -ForegroundColor Gray
    Write-Host '  - Without suspending BitLocker first, Windows will prompt for the' -ForegroundColor Gray
    Write-Host '    48-digit BitLocker Recovery Key at startup.' -ForegroundColor Gray
    Write-Host '****************************************************************************' -ForegroundColor Red
}

$sleepGuarded = $false
$quickEditGuarded = $false
[uint32]$origConsoleMode = 0

function Invoke-SecureBootAuditCompat {
    $os            = Get-WindowsOsInfoCompat
    $hostNameLabel = if ($script:IsWindowsTerminal) { 'Windows Terminal' } else { 'Windows Console Host' }

    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ' Windows 10 & 11 (<= 24H2) Secure Boot 2023 Compatibility Audit v3.1.0' -ForegroundColor Cyan
    Write-Host '============================================================================' -ForegroundColor Cyan
    Write-Host ('  OS / Build  : ' + $os.ProductName + ' ' + $os.Version + ' (Build ' + $os.FullBuild + ', ' + $os.Arch + ')') -ForegroundColor Gray
    Write-Host ('  Console Host: ' + $hostNameLabel + ' | Sleep Guard: ' + $(if ($sleepGuarded) {'Active'} else {'Unavailable'}) + ' | QuickEdit Anti-Pause: ' + $(if ($quickEditGuarded) {'Active'} else {'Unavailable'})) -ForegroundColor DarkGray
    Write-Host ''

    if ($os.BuildNumber -ge 26200) {
        Write-Host '[WRONG OS TRACK] This compatibility script targets Windows 11 24H2 and older (Builds 10240-26199).' -ForegroundColor Yellow
        Write-Host ('                 Detected: ' + $os.ProductName + ' ' + $os.Version + ' (Build ' + $os.FullBuild + ').') -ForegroundColor White
        Write-Host ''
        Write-Host '  ACTION: Run the Main Standalone script for Windows 11 25H2 and newer:' -ForegroundColor Cyan
        Write-Host '          scripts\Check-SecureBoot2023.cmd' -ForegroundColor White
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 11
        return
    }
    if ($os.BuildNumber -lt 10240) {
        Write-Host ('[UNSUPPORTED OS] Detected pre-Windows 10 build (' + $os.FullBuild + '). Windows 10 (1507+) or Windows 11 is required.') -ForegroundColor Red
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 11
        return
    }

    Import-Module SecureBoot -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
    $actionItems  = New-Object System.Collections.Generic.List[string]
    $advisories   = New-Object System.Collections.Generic.List[string]
    $blockerFound = $false

    # [1/8] UEFI Boot Mode & Secure Boot State
    Set-TerminalProgress -State 1 -Percent 15
    $sbInfo = Get-SecureBootStateSafe
    if (-not $sbInfo.Supported) {
        Write-Host '[1/8] Secure Boot State   : UNSUPPORTED / LEGACY BIOS MODE' -ForegroundColor Red
        Write-Host ''
        Write-Host '============================================================================' -ForegroundColor Red
        Write-Host ' DEPLOYMENT BLOCKER: LEGACY BIOS / CSM MODE DETECTED' -ForegroundColor Red
        Write-Host '============================================================================' -ForegroundColor Red
        Write-Host 'REQUIRED REMEDIATION STEPS:' -ForegroundColor Yellow
        Write-Host '  1. Reboot into UEFI/BIOS Setup.' -ForegroundColor White
        Write-Host '  2. Disable Legacy Support / CSM and set Boot Mode to UEFI Native.' -ForegroundColor White
        Write-Host '  3. Enable Secure Boot, save changes, and reboot.' -ForegroundColor White
        Write-Host '  4. If OS disk is MBR, convert with mbr2gpt /convert /allowFullOS or re-image.' -ForegroundColor Gray
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 1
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
    Set-TerminalProgress -State 1 -Percent 25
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
    Set-TerminalProgress -State 1 -Percent 35
    Show-TpmReadinessCompat -IsWin11 $os.IsWin11 -Advisories $advisories

    # [4/8] & [5/8] Enrolled UEFI DB & KEK Certificates
    Set-TerminalProgress -State 1 -Percent 48
    $certs = Get-UefiCertInventory
    if ($null -ne $certs.DbError) {
        Write-Host ('[4/8] Enrolled UEFI DB Certificates: ERROR reading db (' + $certs.DbError + ')') -ForegroundColor Red
        Set-TerminalProgress -State 2 -Percent 100
        $script:ExitCode = 3
        return
    }
    Show-CertInventory -Certs $certs

    # [6/8] Servicing Status, Policy, Firmware Telemetry & TPM-WMI Events
    Set-TerminalProgress -State 1 -Percent 72
    $servicing = Invoke-ServicingAndEventAuditCompat -Certs $certs -ActionItems $actionItems -Advisories $advisories

    # [7/8] Endpoint Security & Defender Tamper Protection
    Set-TerminalProgress -State 1 -Percent 84
    $avList = Show-EndpointSecurityCompat

    # [8/8] BitLocker / Device Encryption & Recovery Key Check
    Set-TerminalProgress -State 1 -Percent 92
    $bl = Get-BitLockerStatusCompat -Drive $env:SystemDrive
    $recText = if ($bl.HasRecoveryPassword -eq $true) { 'Recovery Password Protector PRESENT' } elseif ($bl.HasRecoveryPassword -eq $false) { 'NO Recovery Password Protector Found!' } else { 'Recovery Protector Not Verified' }
    Write-Host '[8/8] BitLocker / Device Encryption Check:'
    Write-Host ('      - System Drive (' + $env:SystemDrive + ')      : ' + $bl.Detail) -ForegroundColor $(if ($bl.Active) {'Yellow'} elseif ($bl.State -eq 'OffOrSuspended') {'Green'} else {'Yellow'})
    if ($bl.Active) {
        Write-Host ('      - Recovery Protector   : ' + $recText) -ForegroundColor $(if ($bl.HasRecoveryPassword -eq $true) {'Cyan'} else {'Red'})
    }

    Show-AuditVerdictAndWarningsCompat -BlockerFound $blockerFound -Certs $certs -Servicing $servicing -AvList $avList -BitLocker $bl -RecText $recText -ActionItems $actionItems -Advisories $advisories
}

try {
    try { $sleepGuarded = [SBCheckCompatNative.ConsoleGuard]::PreventSleep() } catch { }
    try { $quickEditGuarded = [SBCheckCompatNative.ConsoleGuard]::DisableQuickEdit([ref]$origConsoleMode) } catch { }
    Set-TerminalProgress -State 1 -Percent 5
    $null = Invoke-SecureBootAuditCompat
} finally {
    Wait-ExitConfirmation
    Set-TerminalProgress -State 0 -Percent 0
    if ($quickEditGuarded) {
        try { [SBCheckCompatNative.ConsoleGuard]::RestoreConsoleMode($origConsoleMode) } catch { }
    }
    if ($sleepGuarded) {
        try { [SBCheckCompatNative.ConsoleGuard]::RestoreSleep() } catch { }
    }
}

exit $script:ExitCode
