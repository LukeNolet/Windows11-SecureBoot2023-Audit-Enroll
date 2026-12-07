@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: Version : 4.4.0
:: Target  : Windows 10 1507-22H2 / LTSC / ESU and Windows 11 21H2-24H2 (builds 10240-26199)
:: Role    : Secure Boot 2023 certificate enrollment, compatibility track (asks you to type APPLY)
:: Runtime : Windows PowerShell 5.1 (TOOL_PS5_ONLY=1)
:: Help    : Update-SecureBoot-Compat.cmd /?
:: Source  : the PowerShell below is generated from components\ by
::           node tools/sync-components.mjs. Edit components\, not this file.
:: ---- TOOL CONFIG (read by the shared launcher block below) ---------------
set "TOOL_NAME=Secure Boot 2023 Certificate Enrollment - Windows 10 and Windows 11 24H2 and older"
set "TOOL_VERSION=4.4.0"
set "TOOL_TITLE=Secure Boot 2023 Enrollment - Windows 10 / 11 24H2 and older (v4.4.0)"
set "TOOL_ADMIN_REASON=Administrator rights are needed to suspend BitLocker, set AvailableUpdates"
set "TOOL_ADMIN_REASON2=and start the Secure-Boot-Update scheduled task."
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
::   TOOL_REQUIRE_ADMIN(1/0, default 1)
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
if not defined TOOL_REQUIRE_ADMIN set "TOOL_REQUIRE_ADMIN=1"
set "TOOLKIT_LAUNCHER_VERSION=1"
set "TOOLKIT_FORCE_PS5=0"
set "TOOLKIT_NONINTERACTIVE=0"
set "TOOLKIT_SKIP_WT_PROMPT=0"
set "TOOLKIT_ALLOW_PREVIEW=0"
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
if /I "%~1"=="/AllowPreview" (set "TOOLKIT_ALLOW_PREVIEW=1" & shift & goto TK_PARSE)
if /I "%~1"=="-AllowPreview" (set "TOOLKIT_ALLOW_PREVIEW=1" & shift & goto TK_PARSE)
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
echo   /AllowPreview    Use PowerShell 7 PREVIEW (pre-release) without asking when no stable PowerShell 7 exists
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
set "TK_PS7_EXE="
set "TK_PS7_TRUST="
:: PowerShell 7 search order: 1 MSI install, 2 Microsoft Store / MSIX execution alias, 3 the alias found by where.exe
:: (some Windows builds hide the alias from "if exist"), 4 the Store package folder (needs rights to list WindowsApps),
:: 5 PowerShell PREVIEW (MSI or Store alias), only when no stable build exists. Whatever is found is verified as
:: published by Microsoft, and a preview needs consent, before it is used (section 2b below).
if not "%TOOLKIT_FORCE_PS5%"=="1" if exist "%PF64%\PowerShell\7\pwsh.exe" set "TK_PS7_EXE=%PF64%\PowerShell\7\pwsh.exe"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe" set "TK_PS7_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE for /f "delims=" %%P in ('"%SYS_DIR%\where.exe" "%LOCALAPPDATA%\Microsoft\WindowsApps:pwsh.exe" 2^>nul') do if not defined TK_PS7_EXE set "TK_PS7_EXE=%%P" & set "TK_PS7_TRUST=1"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE for /f "delims=" %%P in ('dir /b /ad /o:n "%PF64%\WindowsApps\Microsoft.PowerShell_*__8wekyb3d8bbwe" 2^>nul') do if exist "%PF64%\WindowsApps\%%P\pwsh.exe" set "TK_PS7_EXE=%PF64%\WindowsApps\%%P\pwsh.exe"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE if exist "%PF64%\PowerShell\7-preview\pwsh.exe" set "TK_PS7_EXE=%PF64%\PowerShell\7-preview\pwsh.exe"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh-preview.exe" set "TK_PS7_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh-preview.exe"
if defined TK_PS7_EXE set "TOOLKIT_PS_ENGINE=PowerShell7"
if defined TK_PS7_EXE set "PS_EXE=%TK_PS7_EXE%"
set "TK_FWD="
if "%TOOLKIT_FORCE_PS5%"=="1" set "TK_FWD=%TK_FWD% /ForcePS5"
if "%TOOLKIT_ALLOW_PREVIEW%"=="1" set "TK_FWD=%TK_FWD% /AllowPreview"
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

:: 0. FIND WINDOWS TERMINAL ONCE (the elevation below and the handoff after it both use it;
:: /NoWT and /NonInteractive never look for it)
set "TK_WT_EXE="
if "%TOOLKIT_SKIP_WT_PROMPT%"=="1" goto TK_WT_FOUND
if "%TOOLKIT_NONINTERACTIVE%"=="1" goto TK_WT_FOUND
if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe" set "TK_WT_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe"
if not defined TK_WT_EXE if exist "%PF64%\Windows Terminal\wt.exe" set "TK_WT_EXE=%PF64%\Windows Terminal\wt.exe"
if not defined TK_WT_EXE if exist "%LOCALAPPDATA%\Programs\Windows Terminal\wt.exe" set "TK_WT_EXE=%LOCALAPPDATA%\Programs\Windows Terminal\wt.exe"
if not defined TK_WT_EXE for /f "delims=" %%P in ('"%SYS_DIR%\where.exe" "%LOCALAPPDATA%\Microsoft\WindowsApps:wt.exe" 2^>nul') do if not defined TK_WT_EXE set "TK_WT_EXE=%%P"
if not defined TK_WT_EXE for /f "delims=" %%P in ('dir /b /ad /o:n "%PF64%\WindowsApps\Microsoft.WindowsTerminal_*__8wekyb3d8bbwe" 2^>nul') do if exist "%PF64%\WindowsApps\%%P\wt.exe" set "TK_WT_EXE=%PF64%\WindowsApps\%%P\wt.exe"
:: Use Windows Terminal only when wt.exe is verified as published by Microsoft (signature, or the Microsoft Store package for the alias)
if defined TK_WT_EXE "%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "$p = $env:TK_WT_EXE; $ms = '^CN=Microsoft Corporation(,|$)'; $ok = $false; try { $s = Get-AuthenticodeSignature -LiteralPath $p -ErrorAction Stop; if ($s.Status -eq 'Valid' -and $s.SignerCertificate.Subject -match $ms) { $ok = $true } } catch {}; if (-not $ok -and $p -like '*\WindowsApps\*') { try { $k = @(Get-AppxPackage -Name 'Microsoft.WindowsTerminal' -ErrorAction Stop | Where-Object { $_.PublisherId -eq '8wekyb3d8bbwe' -and $_.Publisher -match $ms }); if ($k.Count -gt 0) { $ok = $true } } catch {} }; if ($ok) { exit 0 } else { exit 20 }" >nul 2>&1
if defined TK_WT_EXE if "%ERRORLEVEL%"=="20" set "TK_WT_EXE="
:TK_WT_FOUND

:: 1. ADMINISTRATOR CHECK (fltmc, then High / System integrity SID; skipped if TOOL_REQUIRE_ADMIN=0)
set "IS_ADMIN=0"
if "%TOOL_REQUIRE_ADMIN%"=="0" goto TK_ADMIN_OK
"%SYS_DIR%\fltmc.exe" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto TK_ADMIN_OK
"%SYS_DIR%\whoami.exe" /groups 2>nul | "%SYS_DIR%\findstr.exe" /C:"S-1-16-12288" /C:"S-1-16-16384" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto TK_ADMIN_OK

if not "%TOOLKIT_NONINTERACTIVE%"=="1" goto TK_NOADMIN_ASK
:: Non-interactive: nobody can answer a UAC question. Write a short log (logs folder next to the
:: script, else %TEMP%) and show one line that points to it. Single-line ifs on purpose: a path
:: with a closing parenthesis would break a parenthesised block.
set "TK_ABORT_WHY=Not running as Administrator (non-interactive session, no elevation offered)."
call :TK_NOADMIN_LOG
if defined TK_LOGDIR echo [ABORTED] Not running as Administrator. Log: %TK_LOGDIR%\Launcher_Debug.log
if not defined TK_LOGDIR echo [ABORTED] Not running as Administrator. No log could be written.
exit /b 1
:TK_NOADMIN_ASK
echo [WARNING] This script was NOT launched as Administrator.
if defined TOOL_ADMIN_REASON echo           %TOOL_ADMIN_REASON%
if defined TOOL_ADMIN_REASON2 echo           %TOOL_ADMIN_REASON2%
echo.
if /I "%TOOL_UAC_DEFAULT%"=="N" (
    "%SYS_DIR%\choice.exe" /C YN /T 60 /D N /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (Defaults to No in 60s): "
) else (
    "%SYS_DIR%\choice.exe" /C YN /T 60 /D Y /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (Defaults to Yes in 60s): "
)
if not "%ERRORLEVEL%"=="1" (
    set "TK_ABORT_WHY=Elevation declined or timed out at the UAC question."
    call :TK_NOADMIN_LOG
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
  "$cmdExe = Join-Path ([Environment]::SystemDirectory) 'cmd.exe'; $wt = [string]$env:TK_WT_EXE;" ^
  "if ($wt.Length -gt 0) { try { $tt = [string]$env:TOOL_TITLE; if ([string]::IsNullOrWhiteSpace($tt)) { $tt = 'Toolkit' }; $rest = [string]$env:TK_FWD + ' ' + [string]$env:TOOLKIT_POSITIONAL1 + [string]$env:TOOLKIT_POSITIONAL_REST;" ^
  "$same = @([Security.Principal.WindowsIdentity]::GetCurrent().Groups | Where-Object { $_.Value -eq 'S-1-5-32-544' }).Count -gt 0;" ^
  "if ($same -and $sp -notmatch '[;\x5E&|<>\x25!\x22]' -and $rest -notmatch '[;\x5E&|<>\x25!]' -and $tt -notmatch '[;\x22]') { $a = ' /NoWT' + $env:TK_FWD; if (-not [string]::IsNullOrEmpty($env:TOOLKIT_POSITIONAL1)) { $a += ' ' + $q + $env:TOOLKIT_POSITIONAL1 + $q + $env:TOOLKIT_POSITIONAL_REST };" ^
  "$argStr = '-w new new-tab --title ' + $q + $tt + $q + ' -- ' + $q + $cmdExe + $q + ' /d /c call ' + $q + $sp + $q + $a;" ^
  "Start-Process -FilePath $wt -ArgumentList $argStr -WorkingDirectory ([Environment]::SystemDirectory) -Verb RunAs -ErrorAction Stop; Write-Host '[INFO] Opened an elevated Windows Terminal window. This window can be closed.'; exit 0 } } catch { $w = $_.Exception; if (($w -is [System.ComponentModel.Win32Exception]) -and $w.NativeErrorCode -eq 1223) { exit 1223 } } };" ^
  "try { $p = Start-Process -FilePath $cmdExe -ArgumentList ('/d /c ' + $q + $inner + $q) -WorkingDirectory ([Environment]::SystemDirectory) -Verb RunAs -PassThru -ErrorAction Stop } catch { exit 1223 };" ^
  "if ($null -eq $p) { exit 0 }; try { $null = $p.Handle; Write-Host '[INFO] Running in the elevated window. This window closes when it finishes.'; $p.WaitForExit(); $c = $p.ExitCode } catch { $c = 0 }; if ($null -eq $c -or [int]$c -eq 1223) { $c = 1 }; exit [int]$c"
set "TK_ELEV_EXIT=%ERRORLEVEL%"
if "%TK_ELEV_EXIT%"=="1223" (
    echo [ERROR] UAC elevation was cancelled, unavailable, or failed.
    pause
    exit /b 1
)
:: The elevated window's exit code (0 when it handed off to Windows Terminal; see README)
if "%TK_ELEV_EXIT%"=="-1073741510" set "TK_ELEV_EXIT=1"
exit /b %TK_ELEV_EXIT%
:: Writes logs\Launcher_Debug.log (one file, overwritten each time) before the payload exists.
:: Falls back to %TEMP%. Sets TK_LOGDIR to the folder used, or clears it when nothing was writable.
:: Records no computer, user or path names.
:TK_NOADMIN_LOG
set "TK_LOGDIR=%SCRIPT_DIR%logs"
if not exist "%TK_LOGDIR%\" md "%TK_LOGDIR%" >nul 2>&1
copy /y nul "%TK_LOGDIR%\Launcher_Debug.log" >nul 2>&1
if errorlevel 1 set "TK_LOGDIR=%TEMP%"
copy /y nul "%TK_LOGDIR%\Launcher_Debug.log" >nul 2>&1
if errorlevel 1 set "TK_LOGDIR="
if not defined TK_LOGDIR exit /b 1
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Launcher log : written before the PowerShell payload started
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Time         : %DATE% %TIME%
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Tool         : %TOOL_NAME% v%TOOL_VERSION%
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Result       : ABORTED, exit code 1
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Reason       : %TK_ABORT_WHY%
if defined TOOL_ADMIN_REASON >>"%TK_LOGDIR%\Launcher_Debug.log" echo Needs admin : %TOOL_ADMIN_REASON%
if defined TOOL_ADMIN_REASON2 >>"%TK_LOGDIR%\Launcher_Debug.log" echo Needs admin : %TOOL_ADMIN_REASON2%
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Next step    : run this script from an elevated window, or accept the UAC question.
exit /b 0

:TK_ADMIN_OK
:: 2. WINDOWS TERMINAL HANDOFF (keeps elevation; /NoWT or /NonInteractive skip it)
if defined WT_SESSION goto TK_WT_DONE
if "%TOOLKIT_SKIP_WT_PROMPT%"=="1" goto TK_WT_DONE
if "%TOOLKIT_NONINTERACTIVE%"=="1" goto TK_WT_DONE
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
:: 2b. VERIFY THE POWERSHELL 7 FOUND ABOVE (runs only in the instance that will run the payload, so a UAC
:: relaunch or the Windows Terminal handoff does not ask twice). Exit 0 = Microsoft stable, 10 = Microsoft
:: PREVIEW, 20 = could not be verified as published by Microsoft.
if not defined TK_PS7_EXE goto TK_PS7_CHECKED
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "$p = $env:TK_PS7_EXE; $ms = '^CN=Microsoft Corporation(,|$)'; $ok = $false; $pre = ($p -match '\\7-preview\\|pwsh-preview\.exe'); try { $s = Get-AuthenticodeSignature -LiteralPath $p -ErrorAction Stop; if ($s.Status -eq 'Valid' -and $s.SignerCertificate.Subject -match $ms) { $ok = $true } } catch {}; if (-not $ok -and $p -like '*\WindowsApps\*') { try { $k = @(Get-AppxPackage -Name 'Microsoft.PowerShell*' -ErrorAction Stop | Where-Object { $_.PublisherId -eq '8wekyb3d8bbwe' -and $_.Publisher -match $ms }); if ($k.Count -gt 0) { $ok = $true } } catch {} }; if ($ok -and -not $pre) { try { $v = (Get-Item -LiteralPath $p -ErrorAction Stop).VersionInfo.ProductVersion; if ($v -match '-(preview|rc)') { $pre = $true } } catch {} }; if (-not $ok) { exit 20 }; if ($pre) { exit 10 }; exit 0" >nul 2>&1
set "TK_PS7_RC=%ERRORLEVEL%"
if "%TK_PS7_RC%"=="0" goto TK_PS7_CHECKED
if "%TK_PS7_RC%"=="10" goto TK_PS7_PREVIEW
echo [WARN] A PowerShell 7 was found but could not be verified as published by Microsoft, so it is not used.
echo        Falling back to Windows PowerShell 5.1.
goto TK_PS7_FALLBACK
:TK_PS7_PREVIEW
echo [WARN] Only PowerShell 7 PREVIEW was found. Preview builds are pre-release and may be unstable.
if "%TOOLKIT_ALLOW_PREVIEW%"=="1" goto TK_PS7_CHECKED
if "%TOOLKIT_NONINTERACTIVE%"=="1" (
    echo        Falling back to Windows PowerShell 5.1 ^(use /AllowPreview to run on the preview^).
    goto TK_PS7_FALLBACK
)
"%SYS_DIR%\choice.exe" /C YN /T 20 /D N /N /M "Use the preview anyway? [Y/N] (Defaults to No in 20s: Windows PowerShell 5.1 is used): "
if "%ERRORLEVEL%"=="1" goto TK_PS7_CHECKED
echo        Falling back to Windows PowerShell 5.1.
:TK_PS7_FALLBACK
set "TK_PS7_EXE="
set "TK_PS7_TRUST="
set "TOOLKIT_PS_ENGINE=WindowsPowerShell5.1"
set "PS_EXE=%PS5_EXE%"
:TK_PS7_CHECKED

:: 3. TOOL ADAPTER (maps TOOLKIT_* to the payload's own names), then the payload
call :TOOL_ADAPTER
if not exist "%PS_EXE%" if not defined TK_PS7_TRUST set "PS_EXE=%PS5_EXE%"
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { Write-Host ('[ERROR] PowerShell is running in ' + $ExecutionContext.SessionState.LanguageMode + ' mode (an AppLocker or Windows Defender Application Control policy). This tool needs FullLanguage mode; ask the administrator of this PC to allow it.') -ForegroundColor Red; exit 1 };" ^
  "try { $tp = [System.IO.Path]::GetTempPath(); $old = [DateTime]::Now.AddDays(-1); foreach ($pat in @('tk_paused_*.tmp', 'tk_replay_*.txt', 'tk_proc_*.out', 'tk_proc_*.err')) { foreach ($f in [System.IO.Directory]::GetFiles($tp, $pat)) { if ([System.IO.File]::GetLastWriteTime($f) -lt $old) { try { [System.IO.File]::Delete($f) } catch {} } } } } catch {};" ^
  "$global:TOOLKIT_EXIT_CODE = $null; try { if (-not [string]::IsNullOrWhiteSpace($env:TOOL_TITLE)) { $Host.UI.RawUI.WindowTitle = $env:TOOL_TITLE } } catch {}; $p = $env:SCRIPT_PATH;" ^
  "$lines = [System.IO.File]::ReadAllLines($p, [System.Text.Encoding]::ASCII); $m = '#' + '===PS1_START==='; $idx = [Array]::IndexOf($lines, $m);" ^
  "if ($idx -lt 0) { [Console]::Error.WriteLine('[ERROR] Embedded payload marker not found.'); exit 1 }; $code = ($lines[($idx + 1)..($lines.Length - 1)] -join [Environment]::NewLine);" ^
  "try { & ([ScriptBlock]::Create($code)) } catch { Write-Host ('[ERROR] ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }; if ($null -ne $global:TOOLKIT_EXIT_CODE) { exit [int]$global:TOOLKIT_EXIT_CODE };" ^
  "exit [int]$env:TOOL_DEFAULT_EXIT"
set "PS_EXIT=%ERRORLEVEL%"
:: Ctrl+C / Ctrl+Break end PowerShell with STATUS_CONTROL_C_EXIT (0xC000013A): report it as 1 (cancelled)
if "%PS_EXIT%"=="-1073741510" set "PS_EXIT=1"

:: 4. SAFETY NET: PowerShell ended while the no-scroll screen was still active
:: (crash or forced exit). Leave the alternate buffer, then replay the output
:: into the normal buffer so it can be scrolled and copied.
if not exist "%TOOLKIT_REPLAY_FILE%" goto TK_REPLAY_DONE
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { [Console]::Write([string][char]27 + '[?1049l') } catch {}"
echo.
echo [INFO] The run ended before the screen was restored. Its output is repeated
echo        below so you can scroll back and copy it.
echo ----------------------------------------------------------------------------
:: The file is UTF-8 (event messages on non-English Windows are not ASCII); "type" would print
:: it in the OEM code page, so PowerShell prints it and "type" is only the fallback.
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { Write-Host ([System.IO.File]::ReadAllText($env:TOOLKIT_REPLAY_FILE, [System.Text.Encoding]::UTF8)) } catch { exit 1 }"
if errorlevel 1 type "%TOOLKIT_REPLAY_FILE%"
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
:: The Secure Boot payload reads the shared TOOLKIT_* variables directly.
goto :eof

#===PS1_START===
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

# >>> COMPONENT components/shared/Toolkit-SafeHelpers.ps1
# ============================================================================
# Component : Toolkit-SafeHelpers
# Version   : 1.2.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: nothing
# Purpose   : Small StrictMode-safe building blocks used by every tool.
#               Get-ToolkitSafeProperty     - read a property without throwing
#               Get-ToolkitItemCount        - count $null / scalar / array safely
#               Invoke-ToolkitNativeCommand - run an .exe, capture stdout+stderr
#                                             and the exit code without PS 5.1
#                                             NativeCommandError under
#                                             ErrorActionPreference = Stop
#               Test-ToolkitAdministrator   - elevated token check
#               Test-ToolkitInteractiveSession - safe to prompt the user?
#               Get-ToolkitRegValue         - read one registry value or a default
#               Get-ToolkitRegistryItem     - all values of a key, 64-bit view (1.1.0)
#               Test-ToolkitRegistryKey     - key exists, 64-bit view (1.1.0)
#             1.2.0: Invoke-ToolkitNativeCommand writes the command line, exit code,
#             duration and output size to the run log (Write-ToolkitTrace from
#             Toolkit-Log, when that component is present; nothing is shown on screen).
#             1.1.0: a 32-bit PowerShell on 64-bit Windows sees HKLM\SOFTWARE
#             through WOW6432Node, where CurrentVersion lacks values such as
#             UBR and InstallDate and the servicing keys do not exist. The two
#             new functions always read the native (64-bit) view, and
#             Get-ToolkitRegValue now uses them.
# Source    : Windows11-EventViewer-Diagnostic v2.5.0 (Common-Helpers.ps1),
#             and Audit Mode v3.1.0 (Get-RegVal), renamed with the Toolkit-
#             prefix. Behaviour is unchanged.
# ============================================================================
Set-StrictMode -Version 2.0

function Get-ToolkitSafeProperty {
    param(
        [Parameter(Mandatory = $false)]
        $InputObject,
        [Parameter(Mandatory = $true)]
        [string]$PropertyName,
        [Parameter(Mandatory = $false)]
        $DefaultValue = $null
    )
    if ($null -eq $InputObject) { return $DefaultValue }
    $prop = $InputObject.PSObject.Properties[$PropertyName]
    if ($null -eq $prop) { return $DefaultValue }
    if ($null -eq $prop.Value) { return $DefaultValue }
    return $prop.Value
}

function Get-ToolkitItemCount {
    param(
        [Parameter(Mandatory = $false)]
        $Items
    )
    if ($null -eq $Items) { return 0 }
    if ($Items -is [System.Array]) { return $Items.Count }
    if ($Items -is [System.Collections.ICollection]) { return $Items.Count }
    return 1
}

function Invoke-ToolkitNativeCommand {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        [Parameter(Mandatory = $false)]
        [string[]]$Arguments = @()
    )
    $prevEap = $ErrorActionPreference
    $lines = New-Object System.Collections.Generic.List[string]
    $code = -1
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $ErrorActionPreference = 'Continue'
        $rawOut = @(& $FilePath @Arguments 2>&1)
        $code = $LASTEXITCODE
        foreach ($item in $rawOut) {
            if ($null -ne $item) {
                $lines.Add([string]$item)
            }
        }
    } catch {
        $lines.Add($_.Exception.Message)
        if ($code -eq 0 -or $code -eq -1) { $code = 1 }
    } finally {
        $ErrorActionPreference = $prevEap
    }
    if (Test-Path -LiteralPath 'Function:\Write-ToolkitTrace') {
        Write-ToolkitTrace 'CMD' ($FilePath + ' ' + ($Arguments -join ' ') + ' => exit ' + $code + ', ' + $lines.Count + ' line(s), ' + [int]$sw.Elapsed.TotalMilliseconds + ' ms')
    }
    return [PSCustomObject]@{
        ExitCode = $code
        Output   = @($lines.ToArray())
    }
}

function Test-ToolkitAdministrator {
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($id)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch {
        return $false
    }
}

function Test-ToolkitInteractiveSession {
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { return $false }
    try {
        if (-not [Environment]::UserInteractive) { return $false }
        if ([Console]::IsInputRedirected) { return $false }
        return $true
    } catch {
        return $false
    }
}

function ConvertTo-ToolkitNativeRegPath {
    param([string]$Path)
    $m = [regex]::Match($Path, '^(?i)(HKLM|HKEY_LOCAL_MACHINE|HKCU|HKEY_CURRENT_USER):?\\(.*)$')
    if (-not $m.Success) { return $null }
    $hive = [Microsoft.Win32.RegistryHive]::LocalMachine
    if ($m.Groups[1].Value -match '^(?i)HKCU|HKEY_CURRENT_USER$') { $hive = [Microsoft.Win32.RegistryHive]::CurrentUser }
    return @($hive, $m.Groups[2].Value.TrimEnd('\'))
}

function Open-ToolkitNativeRegKey {
    param([string]$Path)
    $parts = ConvertTo-ToolkitNativeRegPath -Path $Path
    if ($null -eq $parts) { return $null }
    $view = [Microsoft.Win32.RegistryView]::Default
    if ([Environment]::Is64BitOperatingSystem) { $view = [Microsoft.Win32.RegistryView]::Registry64 }
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($parts[0], $view)
    try {
        return $base.OpenSubKey($parts[1], $false)
    } finally {
        $base.Dispose()
    }
}

function Test-ToolkitRegistryKey {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )
    try {
        $k = Open-ToolkitNativeRegKey -Path $Path
        if ($null -eq $k) {
            if ($null -eq (ConvertTo-ToolkitNativeRegPath -Path $Path)) { return (Test-Path -LiteralPath $Path) }
            return $false
        }
        $k.Dispose()
        return $true
    } catch {
        return (Test-Path -LiteralPath $Path)
    }
}

function Get-ToolkitRegistryItem {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )
    try {
        $k = Open-ToolkitNativeRegKey -Path $Path
        if ($null -eq $k) {
            if ($null -eq (ConvertTo-ToolkitNativeRegPath -Path $Path)) {
                return (Get-ItemProperty -LiteralPath $Path -ErrorAction Stop)
            }
            return $null
        }
        try {
            $h = [ordered]@{}
            foreach ($n in $k.GetValueNames()) {
                $key = $n
                if ([string]::IsNullOrEmpty($key)) { $key = '(default)' }
                $h[$key] = $k.GetValue($n, $null, [Microsoft.Win32.RegistryValueOptions]::None)
            }
            return [PSCustomObject]$h
        } finally {
            $k.Dispose()
        }
    } catch {
        try { return (Get-ItemProperty -LiteralPath $Path -ErrorAction Stop) } catch { return $null }
    }
}

function Get-ToolkitRegValue {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [string]$Name,
        [Parameter(Mandatory = $false)]
        $DefaultValue = $null
    )
    $item = Get-ToolkitRegistryItem -Path $Path
    if ($null -eq $item) { return $DefaultValue }
    return (Get-ToolkitSafeProperty -InputObject $item -PropertyName $Name -DefaultValue $DefaultValue)
}
# <<< COMPONENT components/shared/Toolkit-SafeHelpers.ps1

# >>> COMPONENT components/shared/Toolkit-OsInfo.ps1
# ============================================================================
# Component : Toolkit-OsInfo
# Version   : 1.1.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: core/Toolkit-SafeHelpers.ps1 1.1.0 (Get-ToolkitRegistryItem, so a
#             32-bit host reads the 64-bit CurrentVersion key)
# Purpose   : One shared description of the running Windows installation.
#               Get-ToolkitOsInfo - product, family (Windows 10 / Windows 11 /
#                                   Windows Server), edition, version, build, UBR,
#                                   architecture, install and boot time
#             ProductName in the registry still says "Windows 10" on Windows 11
#             (Microsoft never changed that value). Builds 22000 and later are
#             Windows 11, so the name is corrected here. Every tool must use
#             this instead of reading ProductName directly.
# Source    : Merged from Get-Windows11OsInfo (Secure Boot 2023 Audit & Enroll),
#             Get-InstalledOsInfo (System Repair Toolkit), Get-OsAndAuditState
#             (Audit Mode) and Get-DetailedSystemProfile (Event Viewer).
#             1.1.1: Architecture comes from the machine-wide PROCESSOR_ARCHITECTURE
#             (Session Manager\Environment). An x64 PowerShell 7 emulated on an
#             ARM64 PC sees PROCESSOR_ARCHITECTURE=AMD64 and no
#             PROCESSOR_ARCHITEW6432, so it was reported as x64.
# ============================================================================
Set-StrictMode -Version 2.0

function Get-ToolkitOsInfo {
    [CmdletBinding()]
    param()
    $cvPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $cv = $null
    try { $cv = Get-ToolkitRegistryItem -Path $cvPath } catch {}

    $read = {
        param($Name)
        if ($null -eq $cv) { return $null }
        $p = $cv.PSObject.Properties[$Name]
        if ($null -eq $p) { return $null }
        return $p.Value
    }

    $build = 0
    $buildStr = [string](& $read 'CurrentBuildNumber')
    if (-not [int]::TryParse($buildStr, [ref]$build) -or $build -le 0) {
        try { $build = [int][Environment]::OSVersion.Version.Build } catch { $build = 0 }
    }
    $ubr = & $read 'UBR'
    $ubrInt = -1
    if ($null -ne $ubr) { try { $ubrInt = [int]$ubr } catch { $ubrInt = -1 } }

    $family = 'Windows 10'
    if ($build -ge 22000) { $family = 'Windows 11' }
    $product = [string](& $read 'ProductName')
    if ([string]::IsNullOrWhiteSpace($product)) {
        $product = $family
    } elseif ($build -ge 22000 -and $product -match '^Windows 10\b') {
        $product = $product -replace '^Windows 10\b', 'Windows 11'
    }

    $installType = [string](& $read 'InstallationType')
    if ($installType -like 'Server*' -or $product -match '\bServer\b') { $family = 'Windows Server' }

    $displayVersion = [string](& $read 'DisplayVersion')
    if ([string]::IsNullOrWhiteSpace($displayVersion)) { $displayVersion = [string](& $read 'ReleaseId') }

    $installDate = $null
    $it = & $read 'InstallTime'
    if ($null -ne $it) {
        try { $installDate = [DateTime]::FromFileTimeUtc([int64]$it).ToLocalTime() } catch {}
    }
    if ($null -eq $installDate) {
        $id = & $read 'InstallDate'
        if ($null -ne $id) {
            try { $installDate = ([DateTime]'1970-01-01Z').ToUniversalTime().AddSeconds([double]$id).ToLocalTime() } catch {}
        }
    }

    $osArch = 'x86'
    $nativeArch = ''
    try { $nativeArch = [string](Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' -Name 'PROCESSOR_ARCHITECTURE' -DefaultValue '') } catch {}
    if ([string]::IsNullOrEmpty($nativeArch)) { $nativeArch = [string]$env:PROCESSOR_ARCHITEW6432 }
    if ([string]::IsNullOrEmpty($nativeArch)) { $nativeArch = [string]$env:PROCESSOR_ARCHITECTURE }
    switch -Regex ($nativeArch) {
        'ARM64' { $osArch = 'ARM64' }
        'AMD64' { $osArch = 'x64' }
        default { if ([Environment]::Is64BitOperatingSystem) { $osArch = 'x64' } }
    }

    $lastBoot = $null
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -OperationTimeoutSec 20 -ErrorAction Stop
        $lastBoot = $os.LastBootUpTime
    } catch {}

    $fullBuild = [string]$build
    if ($ubrInt -ge 0) { $fullBuild = [string]$build + '.' + [string]$ubrInt }

    return [PSCustomObject]@{
        ProductName      = $product
        Family           = $family
        EditionId        = [string](& $read 'EditionID')
        InstallationType = $installType
        DisplayVersion   = $displayVersion
        Build            = $build
        Ubr              = $ubrInt
        FullBuild        = $fullBuild
        Architecture     = $osArch
        Is64BitProcess   = [Environment]::Is64BitProcess
        InstallDate      = $installDate
        LastBoot         = $lastBoot
        Summary          = ($product + ' ' + $displayVersion + ' (build ' + $fullBuild + ', ' + $osArch + ')').Replace('  ', ' ')
    }
}
# <<< COMPONENT components/shared/Toolkit-OsInfo.ps1

# >>> COMPONENT components/shared/Toolkit-PowerSource.ps1
# ============================================================================
# Component : Toolkit-PowerSource
# Version   : 1.0.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: nothing (read-only CIM)
# Purpose   : Is the PC on mains power? Long servicing (DISM, feature updates,
#             firmware or Secure Boot changes) must not run on battery.
#               Get-ToolkitPowerSource
#             State: OnAc | OnBattery | NoBattery | Unknown
#             Sources, first that answers wins:
#               1. root\wmi BatteryStatus.PowerOnline (what the battery driver
#                  reports; true when on AC)
#               2. Win32_Battery.BatteryStatus. Per the Win32_Battery
#                  documentation: 1 = discharging ("Other"), 2 = on AC
#                  ("Unknown" in the enum, documented as "the system has access
#                  to AC"), 3 = fully charged, 4 = low, 5 = critical,
#                  6-9 = charging, 10 = undefined, 11 = partially charged.
# Fix       : The earlier Secure Boot copy did not count 3 (fully charged) or
#             11 as AC, so a laptop on AC with a full battery was "Unknown".
# Source    : Get-PowerSourceStatus (Secure Boot 2023 Audit & Enroll) and
#             Test-PowerAndDisk (System Repair Toolkit).
# ============================================================================
Set-StrictMode -Version 2.0

function Get-ToolkitPowerSource {
    [CmdletBinding()]
    param()
    $charge = -1
    $batteries = @()
    try {
        $batteries = @(Get-CimInstance -ClassName Win32_Battery -OperationTimeoutSec 20 -ErrorAction Stop)
    } catch {
        return [PSCustomObject]@{ State = 'Unknown'; ChargePercent = -1; Detail = 'Win32_Battery could not be read: ' + $_.Exception.Message; Source = 'Win32_Battery' }
    }
    if ($batteries.Count -eq 0) {
        return [PSCustomObject]@{ State = 'NoBattery'; ChargePercent = -1; Detail = 'No battery found (desktop or virtual machine, on mains power).'; Source = 'Win32_Battery' }
    }
    foreach ($b in $batteries) {
        $p = $b.PSObject.Properties['EstimatedChargeRemaining']
        if ($null -ne $p -and $null -ne $p.Value) { $charge = [int]$p.Value; break }
    }

    try {
        $ws = @(Get-CimInstance -Namespace 'root\wmi' -ClassName BatteryStatus -OperationTimeoutSec 20 -ErrorAction Stop)
        $online = @($ws | ForEach-Object { $_.PSObject.Properties['PowerOnline'] } | Where-Object { $null -ne $_ -and $null -ne $_.Value } | ForEach-Object { [bool]$_.Value })
        if ($online.Count -gt 0) {
            if ($online -contains $true) {
                return [PSCustomObject]@{ State = 'OnAc'; ChargePercent = $charge; Detail = 'On AC power.'; Source = 'root\wmi BatteryStatus' }
            }
            return [PSCustomObject]@{ State = 'OnBattery'; ChargePercent = $charge; Detail = 'Running on battery.'; Source = 'root\wmi BatteryStatus' }
        }
    } catch {}

    $codes = @($batteries | ForEach-Object { $_.PSObject.Properties['BatteryStatus'] } | Where-Object { $null -ne $_ -and $null -ne $_.Value } | ForEach-Object { [int]$_.Value })
    $onAc = @($codes | Where-Object { $_ -in @(2, 3, 6, 7, 8, 9, 11) }).Count -gt 0
    $onBattery = @($codes | Where-Object { $_ -in @(1, 4, 5) }).Count -gt 0
    if ($onAc) {
        return [PSCustomObject]@{ State = 'OnAc'; ChargePercent = $charge; Detail = 'On AC power.'; Source = 'Win32_Battery' }
    }
    if ($onBattery) {
        return [PSCustomObject]@{ State = 'OnBattery'; ChargePercent = $charge; Detail = 'Running on battery.'; Source = 'Win32_Battery' }
    }
    return [PSCustomObject]@{ State = 'Unknown'; ChargePercent = $charge; Detail = 'Battery present but the power source could not be determined.'; Source = 'Win32_Battery' }
}
# <<< COMPONENT components/shared/Toolkit-PowerSource.ps1

# >>> COMPONENT components/shared/Toolkit-PendingReboot.ps1
# ============================================================================
# Component : Toolkit-PendingReboot
# Version   : 1.1.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: core/Toolkit-SafeHelpers.ps1 1.1.0 (Test-ToolkitRegistryKey, so a
#             32-bit host sees the 64-bit servicing keys)
# Purpose   : One shared answer to "does Windows need a restart before we do
#             more servicing?".
#               Get-ToolkitPendingReboot [-IncludeFirmware]
#             RebootPending is $true only for signals that really mean the
#             servicing stack or Windows Update is waiting for a restart:
#               - CBS RebootPending / RebootInProgress / PackagesPending keys
#               - Windows Update Auto Update\RebootRequired key
#               - %SystemRoot%\WinSxS\pending.xml
#               - a pending computer rename
#               - (-IncludeFirmware) a firmware device reporting
#                 ConfigManagerErrorCode 14 (CM_PROB_NEED_RESTART)
#             PendingFileRenameOperations is reported separately and does NOT
#             set RebootPending: many installers and antivirus products leave
#             entries there permanently, so on its own it causes false alarms.
#             ActiveServicing lists servicing processes that are running now
#             (TiWorker, TrustedInstaller, dism, DismHost).
# Source    : Merged from Get-PendingRebootAndServicingState (Audit Mode),
#             Test-PendingRebootAndFirmwareGate (Secure Boot) and
#             Test-DiskAndReboot (System Repair Toolkit).
# ============================================================================
Set-StrictMode -Version 2.0

function Get-ToolkitPendingReboot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [switch]$IncludeFirmware
    )
    $reasons = New-Object System.Collections.Generic.List[string]
    $cbs = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing'
    foreach ($k in @('RebootPending', 'RebootInProgress', 'PackagesPending')) {
        if (Test-ToolkitRegistryKey -Path ($cbs + '\' + $k)) { $reasons.Add('Component Based Servicing: ' + $k) }
    }
    if (Test-ToolkitRegistryKey -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') {
        $reasons.Add('Windows Update: RebootRequired')
    }
    try {
        if (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'WinSxS\pending.xml')) { $reasons.Add('WinSxS\pending.xml present') }
    } catch {}

    try {
        $active = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName' -Name ComputerName -ErrorAction Stop).ComputerName
        $next   = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName' -Name ComputerName -ErrorAction Stop).ComputerName
        if (-not [string]::IsNullOrEmpty($next) -and $active -ne $next) { $reasons.Add('Computer rename pending (' + $active + ' -> ' + $next + ')') }
    } catch {}

    $firmwarePending = $false
    if ($IncludeFirmware) {
        try {
            foreach ($d in @(Get-CimInstance -ClassName Win32_PnPEntity -Filter "PNPClass='Firmware'" -OperationTimeoutSec 30 -ErrorAction Stop)) {
                $p = $d.PSObject.Properties['ConfigManagerErrorCode']
                if ($null -ne $p -and $null -ne $p.Value -and [int]$p.Value -eq 14) { $firmwarePending = $true }
            }
        } catch {}
        if ($firmwarePending) { $reasons.Add('Firmware device needs a restart (ConfigManagerErrorCode 14)') }
    }

    $pfroCount = 0
    try {
        $sm = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -ErrorAction Stop
        foreach ($name in @('PendingFileRenameOperations', 'PendingFileRenameOperations2')) {
            $p = $sm.PSObject.Properties[$name]
            if ($null -ne $p -and $null -ne $p.Value) {
                $pfroCount += @($p.Value | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) }).Count
            }
        }
    } catch {}

    $activeServicing = New-Object System.Collections.Generic.List[string]
    foreach ($n in @('TiWorker', 'TrustedInstaller', 'dism', 'DismHost')) {
        if (@(Get-Process -Name $n -ErrorAction SilentlyContinue).Count -gt 0) { $activeServicing.Add($n) }
    }

    return [PSCustomObject]@{
        RebootPending          = ($reasons.Count -gt 0)
        Reasons                = [string[]]$reasons.ToArray()
        FirmwarePending        = $firmwarePending
        PendingFileRenameCount = $pfroCount
        ActiveServicing        = [string[]]$activeServicing.ToArray()
    }
}
# <<< COMPONENT components/shared/Toolkit-PendingReboot.ps1

# >>> COMPONENT components/shared/Toolkit-BitLockerStatus.ps1
# ============================================================================
# Component : Toolkit-BitLockerStatus
# Version   : 1.1.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe,
#             Administrator for full detail (Win32_EncryptableVolume)
# Depends on: nothing (read-only; it never suspends or changes BitLocker)
# Purpose   : One shared, read-only BitLocker state for a volume, so every tool
#             gives the same answer before a reboot, firmware, Secure Boot or
#             Sysprep step.
#               Get-ToolkitBitLockerState [-MountPoint C:]
#             Sources, first that answers wins:
#               1. Win32_EncryptableVolume (root\CIMV2\Security\
#                  MicrosoftVolumeEncryption): GetProtectionStatus,
#                  GetConversionStatus, GetKeyProtectors, GetKeyProtectorType,
#                  GetSuspendCount. Needs Administrator.
#               2. Get-BitLockerVolume (BitLocker module, Windows PowerShell 5.1
#                  and PowerShell 7 on editions that include BitLocker).
#             manage-bde text is not parsed: it is translated on non-English
#             Windows, which made earlier copies misread the state.
#
#   Result fields
#     MountPoint, Found, ProtectionOn ($true/$false/$null), Protection
#     (On | Off | Suspended | Unknown), ConversionStatus (FullyDecrypted,
#     FullyEncrypted, EncryptionInProgress, DecryptionInProgress,
#     EncryptionPaused, DecryptionPaused, Unknown), EncryptionPercent,
#     SuspendCount (reboots left before protection resumes, -1 unknown),
#     KeyProtectors (TPM, TpmPin, TpmStartupKey, TpmPinStartupKey,
#     RecoveryPassword, ExternalKey, PublicKey, Passphrase, TpmCertificate,
#     CngProtector), HasRecoveryPassword, HasPreBootPin, RequiresBootInput
#     (1.1.0: $true when a PIN, startup key or passphrase protector means
#     someone must be present at the next boot), Source, Error
# Source    : Merged from Get-BitLockerStatusFromCim / -FromModule (Secure Boot),
#             Get-SystemDriveBitLockerSummary (DiskCheck),
#             Get-FixedVolumeBitLockerState (Audit Mode) and
#             Test-BitLockerPreBootPin (System Repair Toolkit).
#             1.1.1: "Suspended" is reported only for a FULLY encrypted volume.
#             GetProtectionStatus returns PROTECTION OFF for a partially
#             encrypted volume too (encryption still running or paused), so a
#             volume being encrypted was wrongly shown as Suspended.
#             Resolve-ToolkitBitLockerProtection holds the rule (tested offline).
# ============================================================================
Set-StrictMode -Version 2.0

function ConvertTo-ToolkitKeyProtectorName {
    param([int]$Type)
    switch ($Type) {
        1 { return 'TPM' }
        2 { return 'ExternalKey' }
        3 { return 'RecoveryPassword' }
        4 { return 'TpmPin' }
        5 { return 'TpmStartupKey' }
        6 { return 'TpmPinStartupKey' }
        7 { return 'PublicKey' }
        8 { return 'Passphrase' }
        9 { return 'TpmCertificate' }
        10 { return 'CngProtector' }
        default { return 'Unknown' }
    }
}

function Resolve-ToolkitBitLockerProtection {
    # Protection label from the raw values. GetProtectionStatus is OFF for a partially
    # encrypted volume and when the key is in the clear (protectors disabled = suspended),
    # so only a fully encrypted volume with protectors and protection off is Suspended.
    param(
        $ProtectionOn,
        [string]$ConversionStatus = 'Unknown',
        [int]$KeyProtectorCount = 0
    )
    if ($ProtectionOn -eq $true) { return 'On' }
    if ($ProtectionOn -eq $false) {
        if ($ConversionStatus -eq 'FullyEncrypted' -and $KeyProtectorCount -gt 0) { return 'Suspended' }
        return 'Off'
    }
    return 'Unknown'
}

function Get-ToolkitBitLockerState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [ValidatePattern('^[A-Za-z]:$')]
        [string]$MountPoint = $env:SystemDrive
    )
    $r = [ordered]@{
        MountPoint          = $MountPoint.ToUpperInvariant()
        Found               = $false
        ProtectionOn        = $null
        Protection          = 'Unknown'
        ConversionStatus    = 'Unknown'
        EncryptionPercent   = -1
        SuspendCount        = -1
        KeyProtectors       = [string[]]@()
        HasRecoveryPassword = $false
        HasPreBootPin       = $false
        RequiresBootInput   = $false
        Source              = ''
        Error               = ''
    }
    $convNames = @('FullyDecrypted', 'FullyEncrypted', 'EncryptionInProgress', 'DecryptionInProgress', 'EncryptionPaused', 'DecryptionPaused')

    # 1. Win32_EncryptableVolume
    $vol = $null
    try {
        $filter = "DriveLetter='" + $r.MountPoint + "'"
        $vol = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName Win32_EncryptableVolume -Filter $filter -OperationTimeoutSec 30 -ErrorAction Stop) | Select-Object -First 1
    } catch {
        $r.Error = $_.Exception.Message
    }
    if ($null -ne $vol) {
        $r.Found = $true
        $r.Source = 'Win32_EncryptableVolume'
        try {
            $ps = Invoke-CimMethod -InputObject $vol -MethodName GetProtectionStatus -ErrorAction Stop
            if ($ps.ReturnValue -eq 0) {
                if ([int]$ps.ProtectionStatus -eq 1) { $r.ProtectionOn = $true; $r.Protection = 'On' }
                elseif ([int]$ps.ProtectionStatus -eq 0) { $r.ProtectionOn = $false; $r.Protection = 'Off' }
            }
        } catch {}
        try {
            $cs = Invoke-CimMethod -InputObject $vol -MethodName GetConversionStatus -ErrorAction Stop
            if ($cs.ReturnValue -eq 0) {
                $c = [int]$cs.ConversionStatus
                if ($c -ge 0 -and $c -lt $convNames.Count) { $r.ConversionStatus = $convNames[$c] }
                $r.EncryptionPercent = [int]$cs.EncryptionPercentage
            }
        } catch {}
        try {
            $sc = Invoke-CimMethod -InputObject $vol -MethodName GetSuspendCount -ErrorAction Stop
            if ($sc.ReturnValue -eq 0) { $r.SuspendCount = [int]$sc.SuspendCount }
        } catch {}
        try {
            $kp = Invoke-CimMethod -InputObject $vol -MethodName GetKeyProtectors -ErrorAction Stop
            $names = New-Object System.Collections.Generic.List[string]
            if ($kp.ReturnValue -eq 0) {
                foreach ($id in @($kp.VolumeKeyProtectorID)) {
                    if ([string]::IsNullOrEmpty([string]$id)) { continue }
                    try {
                        $kt = Invoke-CimMethod -InputObject $vol -MethodName GetKeyProtectorType -Arguments @{ VolumeKeyProtectorID = [string]$id } -ErrorAction Stop
                        if ($kt.ReturnValue -eq 0) { $names.Add((ConvertTo-ToolkitKeyProtectorName -Type ([int]$kt.KeyProtectorType))) }
                    } catch {}
                }
            }
            $r.KeyProtectors = [string[]]$names.ToArray()
        } catch {}
    } else {
        # 2. BitLocker module
        try {
            if (Get-Command -Name Get-BitLockerVolume -ErrorAction SilentlyContinue) {
                $bv = Get-BitLockerVolume -MountPoint $r.MountPoint -ErrorAction Stop
                if ($null -ne $bv) {
                    $r.Found = $true
                    $r.Source = 'Get-BitLockerVolume'
                    $r.Error = ''
                    $prot = [string]$bv.ProtectionStatus
                    if ($prot -eq 'On') { $r.ProtectionOn = $true; $r.Protection = 'On' }
                    elseif ($prot -eq 'Off') { $r.ProtectionOn = $false; $r.Protection = 'Off' }
                    $vs = [string]$bv.VolumeStatus
                    if ($convNames -contains $vs) { $r.ConversionStatus = $vs }
                    try { $r.EncryptionPercent = [int]$bv.EncryptionPercentage } catch {}
                    $names = New-Object System.Collections.Generic.List[string]
                    foreach ($k in @($bv.KeyProtector)) {
                        if ($null -eq $k) { continue }
                        switch ([string]$k.KeyProtectorType) {
                            'Tpm'                      { $names.Add('TPM') }
                            'TpmPin'                   { $names.Add('TpmPin') }
                            'TpmStartupKey'            { $names.Add('TpmStartupKey') }
                            'TpmPinStartupKey'         { $names.Add('TpmPinStartupKey') }
                            'RecoveryPassword'         { $names.Add('RecoveryPassword') }
                            'NumericalPassword'        { $names.Add('RecoveryPassword') }
                            'ExternalKey'              { $names.Add('ExternalKey') }
                            'Password'                 { $names.Add('Passphrase') }
                            'TpmNetworkKey'            { $names.Add('TpmCertificate') }
                            'AdAccountOrGroup'         { $names.Add('CngProtector') }
                            default                    { $names.Add([string]$k.KeyProtectorType) }
                        }
                    }
                    $r.KeyProtectors = [string[]]$names.ToArray()
                }
            }
        } catch {
            if ([string]::IsNullOrEmpty($r.Error)) { $r.Error = $_.Exception.Message }
        }
    }

    $r.HasRecoveryPassword = (@($r.KeyProtectors) -contains 'RecoveryPassword')
    $r.HasPreBootPin = ((@($r.KeyProtectors) -contains 'TpmPin') -or (@($r.KeyProtectors) -contains 'TpmPinStartupKey'))
    foreach ($kpName in @('TpmPin', 'TpmStartupKey', 'TpmPinStartupKey', 'ExternalKey', 'Passphrase')) {
        if (@($r.KeyProtectors) -contains $kpName) { $r.RequiresBootInput = $true }
    }
    $r.Protection = Resolve-ToolkitBitLockerProtection -ProtectionOn $r.ProtectionOn -ConversionStatus $r.ConversionStatus -KeyProtectorCount (@($r.KeyProtectors).Count)
    return [PSCustomObject]$r
}
# <<< COMPONENT components/shared/Toolkit-BitLockerStatus.ps1

# >>> COMPONENT components/shared/Toolkit-ScrollbackReplay.ps1
# ============================================================================
# Component : Toolkit-ScrollbackReplay
# Version   : 1.1.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: nothing (self-contained)
# Purpose   : Run the tool inside the VT alternate screen buffer ("no-scroll",
#             so the window never scrolls into empty black space), then at
#             finish / error / Ctrl+C return to the normal buffer and REPLAY
#             everything that was printed, so the operator can scroll back and
#             copy/paste the full session text.
#
# How it works
#   1. Enter-ToolkitAltBuffer switches to the alternate buffer and turns on
#      capture. While capture is on, the Write-Host proxy below records every
#      Write-Host call (text, colors, -NoNewline) in memory and, when the
#      launcher provides $env:TOOLKIT_REPLAY_FILE, appends the plain text to
#      that file as a crash-safe copy.
#   2. Exit-ToolkitAltBuffer switches back to the normal buffer and re-prints
#      the captured output (with its colors) between two banner lines, then
#      deletes TOOLKIT_REPLAY_FILE. Call it from the outermost finally block.
#   3. Wait-ToolkitExitKey shows the close prompt in the normal buffer, after
#      QuickEdit has been restored, so text can be selected and copied.
#   4. Launcher contract (crash safety): if PowerShell dies before step 2,
#      TOOLKIT_REPLAY_FILE still exists. The .cmd launcher then emits
#      ESC[?1049l, types the file and pauses. See launcher/ in this repo.
#
# Recommended finally-block order
#   Stop-Transcript (if used) -> restore console input mode (QuickEdit) ->
#   Exit-ToolkitAltBuffer -> Wait-ToolkitExitKey -> other cleanup.
#
# Notes
#   - Only Write-Host output is captured. Output written with
#     [Console]::Write, native tools printing straight to the console, and
#     prompt text typed by choice.exe / Read-Host are not captured.
#   - The proxy is transparent: it forwards the exact bound parameters to
#     Microsoft.PowerShell.Utility\Write-Host, so Start-Transcript still
#     records the output as before.
#   - Capture is capped (default 20000 records); the oldest records are
#     dropped first and the replay banner says how many were dropped.
# ============================================================================
Set-StrictMode -Version 2.0

$script:ToolkitCaptureEnabled  = $false
$script:ToolkitCaptureMax      = 20000
$script:ToolkitCaptureDropped  = 0
$script:ToolkitCaptureBuffer   = New-Object System.Collections.Generic.List[object]
$script:ToolkitAltBufferActive = $false
$script:ToolkitReplayFileOk    = $false
if ($null -eq (Get-Variable -Name ToolkitActivityLineVisible -Scope Script -ErrorAction SilentlyContinue)) {
    $script:ToolkitActivityLineVisible = $false
}

function Write-Host {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false, Position = 0, ValueFromPipeline = $true)]
        [AllowNull()]
        [object]$Object,
        [Parameter(Mandatory = $false)]
        [switch]$NoNewline,
        [Parameter(Mandatory = $false)]
        [object]$Separator,
        [Parameter(Mandatory = $false)]
        [System.ConsoleColor]$ForegroundColor,
        [Parameter(Mandatory = $false)]
        [System.ConsoleColor]$BackgroundColor
    )
    process {
        # A live status line from Toolkit-Activity is erased first so normal
        # output never lands on top of it.
        if ($script:ToolkitActivityLineVisible) {
            try { Clear-ToolkitActivityStatus } catch {}
        }
        if ($script:ToolkitCaptureEnabled) {
            try { Add-ToolkitCaptureRecord -BoundParameters $PSBoundParameters } catch {}
        }
        Microsoft.PowerShell.Utility\Write-Host @PSBoundParameters
    }
}

function Add-ToolkitCaptureRecord {
    param(
        [Parameter(Mandatory = $true)]
        [System.Collections.IDictionary]$BoundParameters
    )
    # $PSBoundParameters is a Dictionary[string, object]. Its IDictionary.Contains is an
    # explicit interface member that PowerShell 7 cannot call ("Cannot find an overload
    # for Contains"), which left the replay empty. The key list is read instead.
    $keys = @($BoundParameters.Keys | ForEach-Object { [string]$_ })
    $text = ''
    if (($keys -contains 'Object') -and $null -ne $BoundParameters['Object']) {
        $obj = $BoundParameters['Object']
        if (($obj -is [System.Collections.IEnumerable]) -and -not ($obj -is [string])) {
            $sep = ' '
            if (($keys -contains 'Separator') -and $null -ne $BoundParameters['Separator']) {
                $sep = [string]$BoundParameters['Separator']
            }
            $parts = New-Object System.Collections.Generic.List[string]
            foreach ($item in $obj) { $parts.Add([string]$item) }
            $text = ($parts.ToArray() -join $sep)
        } else {
            $text = [string]$obj
        }
    }
    $noNl = $false
    if (($keys -contains 'NoNewline')) { $noNl = [bool]$BoundParameters['NoNewline'] }
    $fg = ''
    if (($keys -contains 'ForegroundColor')) { $fg = [string]$BoundParameters['ForegroundColor'] }
    $bg = ''
    if (($keys -contains 'BackgroundColor')) { $bg = [string]$BoundParameters['BackgroundColor'] }

    if ($script:ToolkitCaptureBuffer.Count -ge $script:ToolkitCaptureMax) {
        $script:ToolkitCaptureBuffer.RemoveAt(0)
        $script:ToolkitCaptureDropped++
    }
    $script:ToolkitCaptureBuffer.Add([PSCustomObject]@{
        Text      = $text
        NoNewline = $noNl
        Fg        = $fg
        Bg        = $bg
    })

    if ($script:ToolkitReplayFileOk) {
        try {
            $line = $text
            if (-not $noNl) { $line = $line + [Environment]::NewLine }
            [System.IO.File]::AppendAllText($env:TOOLKIT_REPLAY_FILE, $line, (New-Object System.Text.UTF8Encoding($false)))
        } catch {
            $script:ToolkitReplayFileOk = $false
        }
    }
}

function Enter-ToolkitAltBuffer {
    if ($script:ToolkitAltBufferActive) { return $true }
    try {
        $esc = [char]27
        [Console]::Write(($esc + '[?1049h' + $esc + '[2J' + $esc + '[H'))
    } catch {
        return $false
    }
    $script:ToolkitAltBufferActive = $true
    $script:ToolkitCaptureBuffer.Clear()
    $script:ToolkitCaptureDropped = 0
    $script:ToolkitReplayFileOk = $false
    if (-not [string]::IsNullOrWhiteSpace($env:TOOLKIT_REPLAY_FILE)) {
        try {
            [System.IO.File]::WriteAllText($env:TOOLKIT_REPLAY_FILE, '', (New-Object System.Text.UTF8Encoding($false)))
            $script:ToolkitReplayFileOk = $true
        } catch {
            $script:ToolkitReplayFileOk = $false
        }
    }
    $script:ToolkitCaptureEnabled = $true
    return $true
}

function Invoke-ToolkitCaptureReplay {
    $count = $script:ToolkitCaptureBuffer.Count
    if ($count -eq 0) { return }
    $rule = '----------------------------------------------------------------------------'
    Microsoft.PowerShell.Utility\Write-Host ''
    Microsoft.PowerShell.Utility\Write-Host $rule -ForegroundColor DarkGray
    Microsoft.PowerShell.Utility\Write-Host ' SESSION OUTPUT (scrollback restored - scroll up, select and copy as needed)' -ForegroundColor DarkGray
    if ($script:ToolkitCaptureDropped -gt 0) {
        Microsoft.PowerShell.Utility\Write-Host (' Note: the first ' + $script:ToolkitCaptureDropped + ' line(s) were dropped from this replay; see the log file for the full text.') -ForegroundColor DarkGray
    }
    Microsoft.PowerShell.Utility\Write-Host $rule -ForegroundColor DarkGray
    foreach ($rec in $script:ToolkitCaptureBuffer) {
        $p = @{ Object = $rec.Text }
        if ($rec.NoNewline) { $p['NoNewline'] = $true }
        if (-not [string]::IsNullOrEmpty($rec.Fg)) { $p['ForegroundColor'] = $rec.Fg }
        if (-not [string]::IsNullOrEmpty($rec.Bg)) { $p['BackgroundColor'] = $rec.Bg }
        try {
            Microsoft.PowerShell.Utility\Write-Host @p
        } catch {
            try { [Console]::WriteLine($rec.Text) } catch {}
        }
    }
    Microsoft.PowerShell.Utility\Write-Host ''
    Microsoft.PowerShell.Utility\Write-Host $rule -ForegroundColor DarkGray
    Microsoft.PowerShell.Utility\Write-Host ' END OF SESSION OUTPUT' -ForegroundColor DarkGray
    Microsoft.PowerShell.Utility\Write-Host $rule -ForegroundColor DarkGray
}

function Exit-ToolkitAltBuffer {
    param(
        [Parameter(Mandatory = $false)]
        [switch]$NoReplay
    )
    if (-not $script:ToolkitAltBufferActive) { return }
    $script:ToolkitCaptureEnabled = $false
    try { [Console]::Write(([char]27 + '[?1049l')) } catch {}
    $script:ToolkitAltBufferActive = $false
    if (-not $NoReplay) {
        try { Invoke-ToolkitCaptureReplay } catch {}
    }
    $script:ToolkitCaptureBuffer.Clear()
    if (-not [string]::IsNullOrWhiteSpace($env:TOOLKIT_REPLAY_FILE)) {
        try {
            if (Test-Path -LiteralPath $env:TOOLKIT_REPLAY_FILE) {
                Remove-Item -LiteralPath $env:TOOLKIT_REPLAY_FILE -Force -ErrorAction SilentlyContinue
            }
        } catch {}
    }
    $script:ToolkitReplayFileOk = $false
}

function Wait-ToolkitExitKey {
    param(
        [Parameter(Mandatory = $false)]
        [string]$PausedFlagPath = '',
        [Parameter(Mandatory = $false)]
        [string]$Message = 'Press ENTER or ESC to close this window...'
    )
    $prevCtrlC = $false
    $ctrlCSet = $false
    try {
        Microsoft.PowerShell.Utility\Write-Host ''
        Microsoft.PowerShell.Utility\Write-Host '============================================================================' -ForegroundColor DarkGray
        Microsoft.PowerShell.Utility\Write-Host 'Tip: select text with the mouse and press Ctrl+C or ENTER to copy it.' -ForegroundColor DarkGray
        Microsoft.PowerShell.Utility\Write-Host $Message -ForegroundColor White -NoNewline
        try {
            $prevCtrlC = [Console]::TreatControlCAsInput
            [Console]::TreatControlCAsInput = $true
            $ctrlCSet = $true
        } catch {}
        Start-Sleep -Milliseconds 250
        while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
        while ($true) {
            $k = [Console]::ReadKey($true)
            if ($k.Key -eq [ConsoleKey]::Enter -or $k.Key -eq [ConsoleKey]::Escape) { break }
        }
        Microsoft.PowerShell.Utility\Write-Host ''
    } catch {
        try { [void](Read-Host '') } catch {}
    } finally {
        if ($ctrlCSet) {
            try { [Console]::TreatControlCAsInput = $prevCtrlC } catch {}
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($PausedFlagPath)) {
        try { [System.IO.File]::WriteAllText($PausedFlagPath, '1', [System.Text.Encoding]::ASCII) } catch {}
    }
}
# <<< COMPONENT components/shared/Toolkit-ScrollbackReplay.ps1

# >>> COMPONENT components/shared/Toolkit-SessionGuards.ps1
# ============================================================================
# Component : Toolkit-SessionGuards
# Version   : 1.0.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: console/Toolkit-ScrollbackReplay.ps1 (Enter-/Exit-ToolkitAltBuffer)
# Purpose   : Session-only console and power guards. Nothing is written to the
#             registry or the power plan; everything is restored on exit.
#               - QuickEdit off while running (a stray click can't pause the run)
#               - Idle sleep blocked while running (SetThreadExecutionState)
#               - VT processing enabled on conhost.exe so escape codes work
#               - No-scroll alternate buffer (default on, -AllowScroll to skip)
#               - Windows Terminal taskbar progress (OSC 9;4)
#             Exit-ToolkitSessionGuards restores QuickEdit FIRST, then leaves
#             the alternate buffer and replays the session output, so the
#             operator can scroll back and select/copy text immediately.
# Source    : Merged from Windows11-EventViewer-Diagnostic v2.5.0
#             (Session-Guards.ps1) and Windows11-AuditMode-Sysprep v3.1.0
#             (Repair-ConsoleProgress.ps1).
#             1.0.1: VT support is checked on the console itself, not assumed from
#             WT_SESSION. A console window started from Windows Terminal (for
#             example with "start" or a second UAC prompt) inherits WT_SESSION
#             but is conhost.exe; without VT on, the no-scroll and taskbar escape
#             codes were printed as text there.
# ============================================================================
Set-StrictMode -Version 2.0

$script:ToolkitGuardWin32Loaded      = $false
$script:ToolkitGuardInputHandle      = [IntPtr]::Zero
$script:ToolkitGuardInputMode        = [uint32]0
$script:ToolkitGuardInputModeSaved   = $false
$script:ToolkitGuardOutputHandle     = [IntPtr]::Zero
$script:ToolkitGuardOutputMode       = [uint32]0
$script:ToolkitGuardOutputModeSaved  = $false
$script:ToolkitGuardSleepActive      = $false
$script:ToolkitGuardIsWindowsTerminal = (-not [string]::IsNullOrEmpty($env:WT_SESSION))
$script:ToolkitGuardVtOk             = $true

function Initialize-ToolkitGuardInterop {
    if ($script:ToolkitGuardWin32Loaded) { return }
    if ($null -ne ('ToolkitConsoleGuard' -as [type])) {
        $script:ToolkitGuardWin32Loaded = $true
        return
    }
    $csCode = @'
using System;
using System.Runtime.InteropServices;

public static class ToolkitConsoleGuard {
    public const int STD_INPUT_HANDLE = -10;
    public const int STD_OUTPUT_HANDLE = -11;
    public const uint ENABLE_VIRTUAL_TERMINAL_PROCESSING = 0x0004;
    public const uint ENABLE_QUICK_EDIT_MODE = 0x0040;
    public const uint ENABLE_EXTENDED_FLAGS = 0x0080;
    public const uint ES_CONTINUOUS = 0x80000000;
    public const uint ES_SYSTEM_REQUIRED = 0x00000001;

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern uint SetThreadExecutionState(uint esFlags);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr GetStdHandle(int nStdHandle);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool GetConsoleMode(IntPtr hConsoleHandle, out uint lpMode);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool SetConsoleMode(IntPtr hConsoleHandle, uint dwMode);
}
'@
    try {
        Add-Type -TypeDefinition $csCode -Language CSharp -ErrorAction Stop
        $script:ToolkitGuardWin32Loaded = $true
    } catch {
        $script:ToolkitGuardWin32Loaded = $false
    }
}

function Set-ToolkitTaskbarProgress {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 4)]
        [int]$State,
        [Parameter(Mandatory = $false)]
        [int]$Percent = 0
    )
    if (-not $script:ToolkitGuardIsWindowsTerminal -or -not $script:ToolkitGuardVtOk) { return }
    $p = [Math]::Max(0, [Math]::Min(100, $Percent))
    try {
        [Console]::Write(('{0}]9;4;{1};{2}{3}' -f [char]27, $State, $p, [char]7))
    } catch {}
}

function Enter-ToolkitSessionGuards {
    param(
        [Parameter(Mandatory = $false)]
        [bool]$AllowScroll = $false,
        [Parameter(Mandatory = $false)]
        [bool]$NonInteractive = $false
    )
    Initialize-ToolkitGuardInterop
    $invalidHandle = New-Object System.IntPtr(-1)
    $quickEditOff = $false
    $vtReady = $false
    $vtKnown = $false

    if ($script:ToolkitGuardWin32Loaded) {
        # 1. Idle sleep guard
        try {
            $flags = [uint32]([ToolkitConsoleGuard]::ES_CONTINUOUS -bor [ToolkitConsoleGuard]::ES_SYSTEM_REQUIRED)
            $script:ToolkitGuardSleepActive = ([ToolkitConsoleGuard]::SetThreadExecutionState($flags) -ne 0)
        } catch {
            $script:ToolkitGuardSleepActive = $false
        }

        # 2. QuickEdit off (original input mode saved for exact restore)
        try {
            $hIn = [ToolkitConsoleGuard]::GetStdHandle([ToolkitConsoleGuard]::STD_INPUT_HANDLE)
            $mode = [uint32]0
            if ($hIn -ne [IntPtr]::Zero -and $hIn -ne $invalidHandle -and [ToolkitConsoleGuard]::GetConsoleMode($hIn, [ref]$mode)) {
                $script:ToolkitGuardInputHandle = $hIn
                $script:ToolkitGuardInputMode = $mode
                $clearMask = [uint32]([uint32]::MaxValue -bxor [ToolkitConsoleGuard]::ENABLE_QUICK_EDIT_MODE)
                $newMode = [uint32](([uint32]$mode -band $clearMask) -bor [ToolkitConsoleGuard]::ENABLE_EXTENDED_FLAGS)
                if ([ToolkitConsoleGuard]::SetConsoleMode($hIn, $newMode)) {
                    $script:ToolkitGuardInputModeSaved = $true
                    $quickEditOff = $true
                }
            }
        } catch {}

        # 3. VT processing so the alternate buffer and taskbar escape codes work. Checked
        #    on the console itself, also when WT_SESSION is set (see 1.0.1 above).
        try {
            $hOut = [ToolkitConsoleGuard]::GetStdHandle([ToolkitConsoleGuard]::STD_OUTPUT_HANDLE)
            $outMode = [uint32]0
            $vtBit = [ToolkitConsoleGuard]::ENABLE_VIRTUAL_TERMINAL_PROCESSING
            if ($hOut -ne [IntPtr]::Zero -and $hOut -ne $invalidHandle -and [ToolkitConsoleGuard]::GetConsoleMode($hOut, [ref]$outMode)) {
                $vtKnown = $true
                if (([uint32]$outMode -band $vtBit) -ne 0) {
                    $vtReady = $true
                } elseif ([ToolkitConsoleGuard]::SetConsoleMode($hOut, [uint32]([uint32]$outMode -bor $vtBit))) {
                    $script:ToolkitGuardOutputHandle = $hOut
                    $script:ToolkitGuardOutputMode = $outMode
                    $script:ToolkitGuardOutputModeSaved = $true
                    $vtReady = $true
                }
            }
        } catch {}
    }
    # Output redirected or the console API unavailable: fall back to what WT_SESSION says
    if (-not $vtKnown) { $vtReady = $script:ToolkitGuardIsWindowsTerminal }
    $script:ToolkitGuardVtOk = $vtReady

    # 4. No-scroll alternate buffer (interactive, VT-capable, not redirected, no /AllowScroll)
    $noScroll = $false
    $interactiveOut = $false
    try {
        $interactiveOut = (-not $NonInteractive) -and [Environment]::UserInteractive -and (-not [Console]::IsOutputRedirected)
    } catch {
        $interactiveOut = $false
    }
    if ((-not $AllowScroll) -and $interactiveOut -and $vtReady) {
        $noScroll = Enter-ToolkitAltBuffer
    }

    return [PSCustomObject]@{
        Host         = $(if ($script:ToolkitGuardIsWindowsTerminal) { 'Windows Terminal' } else { 'Console Host' })
        QuickEditOff = $quickEditOff
        SleepGuard   = $script:ToolkitGuardSleepActive
        NoScroll     = $noScroll
        VtReady      = $vtReady
    }
}

function Exit-ToolkitSessionGuards {
    param(
        [Parameter(Mandatory = $false)]
        [switch]$NoReplay
    )
    Set-ToolkitTaskbarProgress -State 0 -Percent 0

    # Restore QuickEdit before the replay so the operator can select text at once
    if ($script:ToolkitGuardWin32Loaded -and $script:ToolkitGuardInputModeSaved) {
        try {
            $restoreMode = [uint32]([uint32]$script:ToolkitGuardInputMode -bor [ToolkitConsoleGuard]::ENABLE_EXTENDED_FLAGS)
            [void][ToolkitConsoleGuard]::SetConsoleMode($script:ToolkitGuardInputHandle, $restoreMode)
        } catch {}
        $script:ToolkitGuardInputModeSaved = $false
    }

    # Leave the alternate buffer (needs VT still on) and replay the session output
    if ($NoReplay) {
        Exit-ToolkitAltBuffer -NoReplay
    } else {
        Exit-ToolkitAltBuffer
    }

    if ($script:ToolkitGuardWin32Loaded -and $script:ToolkitGuardOutputModeSaved) {
        try { [void][ToolkitConsoleGuard]::SetConsoleMode($script:ToolkitGuardOutputHandle, $script:ToolkitGuardOutputMode) } catch {}
        $script:ToolkitGuardOutputModeSaved = $false
    }

    if ($script:ToolkitGuardWin32Loaded -and $script:ToolkitGuardSleepActive) {
        try { [void][ToolkitConsoleGuard]::SetThreadExecutionState([ToolkitConsoleGuard]::ES_CONTINUOUS) } catch {}
        $script:ToolkitGuardSleepActive = $false
    }
}
# <<< COMPONENT components/shared/Toolkit-SessionGuards.ps1

# >>> COMPONENT components/shared/Toolkit-Activity.ps1
# ============================================================================
# Component : Toolkit-Activity
# Version   : 1.1.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: optional console/Toolkit-SessionGuards.ps1 (Set-ToolkitTaskbarProgress,
#             used for the Windows Terminal tab/taskbar indicator when loaded);
#             optional logging/Toolkit-Log.ps1 (1.1.0: every step is also written to
#             the run log through Write-ToolkitTrace, never on screen)
# Purpose   : Show that a tool is running and how far it has got WITHOUT
#             Write-Progress. Write-Progress draws a block at the top of the
#             window that does not survive the no-scroll alternate buffer,
#             leaves artifacts on conhost, is lost from logs, and does not move
#             while a native program (dism.exe, sfc.exe, chkdsk.exe) is busy.
#
#             Four indicators, all optional and all safe to call when the
#             console is redirected or non-interactive:
#               1. Step lines   "[06:14:02] Step 3 of 7: DISM ScanHealth"
#                               (Write-Host, so they are logged and replayed)
#               2. Live status  one line redrawn in place with a spinner,
#                               the step, the label, percent if known and the
#                               elapsed time. Never logged (it is transient).
#               3. Heartbeat    the window title changes every second
#                               "[/ RUNNING 03:12 3/7 42%] Tool - Label"
#                               from a background runspace, so the operator can
#                               see the script is alive even while the main
#                               thread is blocked in a long cmdlet or exe.
#               4. Taskbar      Windows Terminal tab/taskbar progress (OSC 9;4):
#                               percent when known, indeterminate otherwise,
#                               warning state (yellow) while waiting for input.
#
#   Start-ToolkitActivity            -Name <tool> [-TotalSteps <n>] [-NoHeartbeat]
#   Set-ToolkitActivityStep          -Step <n> -Label <text> [-Percent <0-100>]
#   Write-ToolkitActivityStatus      [-Text <text>] [-Percent <0-100>]
#   Clear-ToolkitActivityStatus
#   Set-ToolkitActivityWaiting       [-Waiting <bool>] [-Reason <text>]
#   Invoke-ToolkitProcessWithActivity -FilePath <exe> [-ArgumentList <string|string[]>]
#                                     [-Label <text>] [-LogPath <file>] [-Quiet]
#   Stop-ToolkitActivity             [-Result Completed|Failed|Cancelled]
#   Format-ToolkitDuration           -Duration <TimeSpan>
#
# Invoke-ToolkitProcessWithActivity runs a console program with its output
# redirected to a temporary file and follows that file: lines the program
# overwrites with carriage returns (progress bars such as
# "[=====   42.0%   ]" or "Verification 42% complete.") update the live status
# line and the percent instead of flooding the screen; every other line is
# printed once with Write-Host. sfc.exe writes UTF-16 when redirected and dism
# writes the OEM code page; both are detected. The program is never killed:
# if the script is stopped with Ctrl+C the program keeps running and a warning
# says so.
#
# 1.0.2: arguments are quoted with the Windows (CommandLineToArgvW) rules, so a
# value ending in a backslash ("C:\Mount Dir\") no longer swallows its closing
# quote; an exit code that cannot be read is reported as -1, never as 0.
#
# Call Stop-ToolkitActivity in the outermost finally block, BEFORE
# Exit-ToolkitSessionGuards, so the title and taskbar are restored first.
# ============================================================================
Set-StrictMode -Version 2.0

$script:ToolkitActivityState = [hashtable]::Synchronized(@{
    Name       = ''
    Label      = ''
    Step       = 0
    Total      = 0
    Percent    = -1
    Waiting    = $false
    Running    = $false
    StartedUtc = [DateTime]::UtcNow
    StepUtc    = [DateTime]::UtcNow
})
$script:ToolkitActivityLineVisible = $false
$script:ToolkitActivityLineWidth   = 0
$script:ToolkitActivitySpin        = 0
$script:ToolkitActivityOrigTitle   = $null
$script:ToolkitActivityHeartbeat   = $null
$script:ToolkitActivityTaskbarOk   = $false
$script:ToolkitActivityLastTaskbar = ''

function Format-ToolkitDuration {
    param(
        [Parameter(Mandatory = $true)]
        [TimeSpan]$Duration
    )
    $total = [int64][Math]::Floor($Duration.TotalSeconds)
    if ($total -lt 0) { $total = 0 }
    $h = [int64][Math]::Floor($total / 3600)
    $m = [int64][Math]::Floor(($total % 3600) / 60)
    $s = [int64]($total % 60)
    if ($h -gt 0) { return ('{0}h {1:00}m {2:00}s' -f $h, $m, $s) }
    if ($m -gt 0) { return ('{0}m {1:00}s' -f $m, $s) }
    return ('{0}s' -f $s)
}

function Test-ToolkitActivityLiveConsole {
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { return $false }
    try {
        if (-not [Environment]::UserInteractive) { return $false }
        if ([Console]::IsOutputRedirected) { return $false }
        return $true
    } catch {
        return $false
    }
}

function Set-ToolkitActivityTaskbar {
    param([int]$State, [int]$Percent = 0)
    if (-not $script:ToolkitActivityTaskbarOk) { return }
    $key = [string]$State + ':' + [string]$Percent
    if ($key -eq $script:ToolkitActivityLastTaskbar) { return }
    $script:ToolkitActivityLastTaskbar = $key
    try { Set-ToolkitTaskbarProgress -State $State -Percent $Percent } catch {}
}

function Update-ToolkitActivityTaskbar {
    $st = $script:ToolkitActivityState
    if (-not $st.Running) { return }
    if ($st.Waiting) {
        $p = [Math]::Max(0, [int]$st.Percent)
        Set-ToolkitActivityTaskbar -State 4 -Percent $p
    } elseif ($st.Percent -ge 0) {
        Set-ToolkitActivityTaskbar -State 1 -Percent ([int]$st.Percent)
    } else {
        Set-ToolkitActivityTaskbar -State 3 -Percent 0
    }
}

function Start-ToolkitActivityHeartbeat {
    if ($null -ne $script:ToolkitActivityHeartbeat) { return }
    $body = {
        param($S)
        $frames = @('|', '/', '-', '\')
        $i = 0
        while ($S.Running) {
            try {
                $el = [DateTime]::UtcNow - $S.StartedUtc
                $sec = [int64][Math]::Floor($el.TotalSeconds)
                if ($sec -ge 3600) {
                    $clock = '{0}:{1:00}:{2:00}' -f [int64][Math]::Floor($sec / 3600), [int64][Math]::Floor(($sec % 3600) / 60), ($sec % 60)
                } else {
                    $clock = '{0:00}:{1:00}' -f [int64][Math]::Floor($sec / 60), ($sec % 60)
                }
                $tag = 'RUNNING'
                if ($S.Waiting) { $tag = 'WAITING FOR INPUT' }
                $extra = ''
                if ($S.Total -gt 0 -and $S.Step -gt 0) { $extra += ' ' + $S.Step + '/' + $S.Total }
                if ($S.Percent -ge 0) { $extra += ' ' + $S.Percent + '%' }
                $t = '[' + $frames[$i % 4] + ' ' + $tag + ' ' + $clock + $extra + '] ' + $S.Name
                if (-not [string]::IsNullOrEmpty($S.Label)) { $t += ' - ' + $S.Label }
                [Console]::Title = $t
            } catch {}
            $i++
            Start-Sleep -Milliseconds 1000
        }
    }
    try {
        $ps = [PowerShell]::Create()
        [void]$ps.AddScript($body.ToString()).AddArgument($script:ToolkitActivityState)
        $handle = $ps.BeginInvoke()
        $script:ToolkitActivityHeartbeat = @{ PS = $ps; Handle = $handle }
    } catch {
        $script:ToolkitActivityHeartbeat = $null
    }
}

function Stop-ToolkitActivityHeartbeat {
    $hb = $script:ToolkitActivityHeartbeat
    if ($null -eq $hb) { return }
    $script:ToolkitActivityHeartbeat = $null
    try {
        [void]$hb.Handle.AsyncWaitHandle.WaitOne(2000)
        if (-not $hb.Handle.IsCompleted) { [void]$hb.PS.Stop() }
    } catch {}
    try { $hb.PS.Dispose() } catch {}
}

function Start-ToolkitActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,
        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 1000)]
        [int]$TotalSteps = 0,
        [Parameter(Mandatory = $false)]
        [switch]$NoHeartbeat
    )
    $st = $script:ToolkitActivityState
    $st.Name = $Name
    $st.Label = 'Starting'
    $st.Step = 0
    $st.Total = $TotalSteps
    $st.Percent = -1
    $st.Waiting = $false
    $st.StartedUtc = [DateTime]::UtcNow
    $st.StepUtc = [DateTime]::UtcNow
    $st.Running = $true

    if ($null -eq $script:ToolkitActivityOrigTitle) {
        try { $script:ToolkitActivityOrigTitle = [Console]::Title } catch { $script:ToolkitActivityOrigTitle = $null }
    }
    $script:ToolkitActivityTaskbarOk = ($null -ne (Get-Command -Name Set-ToolkitTaskbarProgress -CommandType Function -ErrorAction SilentlyContinue))
    $script:ToolkitActivityLastTaskbar = ''
    Update-ToolkitActivityTaskbar
    if (-not $NoHeartbeat) { Start-ToolkitActivityHeartbeat }
}

function Clear-ToolkitActivityStatus {
    if (-not $script:ToolkitActivityLineVisible) { return }
    $script:ToolkitActivityLineVisible = $false
    try {
        $w = [Math]::Max(1, $script:ToolkitActivityLineWidth)
        [Console]::Write(([string][char]13 + (' ' * $w) + [string][char]13))
    } catch {}
}

function Set-ToolkitActivityStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 1000)]
        [int]$Step,
        [Parameter(Mandatory = $true)]
        [string]$Label,
        [Parameter(Mandatory = $false)]
        [ValidateRange(-1, 100)]
        [int]$Percent = -1
    )
    $st = $script:ToolkitActivityState
    Clear-ToolkitActivityStatus
    $st.Step = $Step
    $st.Label = $Label
    $st.Waiting = $false
    $st.StepUtc = [DateTime]::UtcNow
    if ($Percent -ge 0) {
        $st.Percent = $Percent
    } elseif ($st.Total -gt 0 -and $Step -gt 0) {
        $st.Percent = [int][Math]::Floor(100.0 * ($Step - 1) / $st.Total)
    } else {
        $st.Percent = -1
    }
    $head = '[' + (Get-Date).ToString('HH:mm:ss') + '] '
    if ($st.Total -gt 0 -and $Step -gt 0) {
        $head += 'Step ' + $Step + ' of ' + $st.Total + ': '
    }
    Write-Host ''
    Write-Host ($head + $Label) -ForegroundColor Cyan
    if (Test-Path -LiteralPath 'Function:\Write-ToolkitTrace') {
        Write-ToolkitTrace 'STEP' ('step ' + $Step + '/' + $st.Total + ': ' + $Label)
    }
    Update-ToolkitActivityTaskbar
}

function Write-ToolkitActivityStatus {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Text = '',
        [Parameter(Mandatory = $false)]
        [double]$Percent = -1
    )
    $st = $script:ToolkitActivityState
    if ($Percent -ge 0) {
        $st.Percent = [int][Math]::Min(100, [Math]::Floor($Percent))
        Update-ToolkitActivityTaskbar
    }
    if (-not (Test-ToolkitActivityLiveConsole)) { return }

    $frames = @('|', '/', '-', '\')
    $script:ToolkitActivitySpin++
    $spin = $frames[$script:ToolkitActivitySpin % 4]
    $line = '  [' + $spin + '] '
    if ($st.Total -gt 0 -and $st.Step -gt 0) { $line += $st.Step.ToString() + '/' + $st.Total + ' ' }
    $label = $Text
    if ([string]::IsNullOrEmpty($label)) { $label = [string]$st.Label }
    $line += $label
    if ($Percent -ge 0) {
        $line += '  ' + $Percent.ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture) + '%'
    } elseif ($st.Percent -ge 0 -and [string]::IsNullOrEmpty($Text)) {
        $line += '  ' + $st.Percent + '%'
    }
    $line += '  ' + (Format-ToolkitDuration -Duration ([DateTime]::UtcNow - $st.StepUtc))
    if ($st.Waiting) { $line += '  (waiting for input)' }

    $width = 79
    try {
        $ww = [int][Console]::WindowWidth
        if ($ww -gt 20) { $width = $ww - 1 }
    } catch {}
    if ($line.Length -gt $width) { $line = $line.Substring(0, $width) }
    $pad = [Math]::Max($line.Length, $script:ToolkitActivityLineWidth)
    try {
        [Console]::Write(([string][char]13 + $line.PadRight($pad)))
        $script:ToolkitActivityLineVisible = $true
        $script:ToolkitActivityLineWidth = $pad
    } catch {}
}

function Set-ToolkitActivityWaiting {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [bool]$Waiting = $true,
        [Parameter(Mandatory = $false)]
        [string]$Reason = ''
    )
    $st = $script:ToolkitActivityState
    Clear-ToolkitActivityStatus
    $st.Waiting = $Waiting
    Update-ToolkitActivityTaskbar
}

function Stop-ToolkitActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [ValidateSet('Completed', 'Failed', 'Cancelled', 'Silent')]
        [string]$Result = 'Completed'
    )
    $st = $script:ToolkitActivityState
    Clear-ToolkitActivityStatus
    $wasRunning = [bool]$st.Running
    $st.Running = $false
    Stop-ToolkitActivityHeartbeat
    if ($wasRunning) {
        Set-ToolkitActivityTaskbar -State 0 -Percent 0
        if ($Result -ne 'Silent') {
            $took = Format-ToolkitDuration -Duration ([DateTime]::UtcNow - $st.StartedUtc)
            $color = 'Gray'
            if ($Result -eq 'Failed') { $color = 'Red' } elseif ($Result -eq 'Cancelled') { $color = 'Yellow' }
            Write-Host ('[' + (Get-Date).ToString('HH:mm:ss') + '] ' + $st.Name + ' ' + $Result.ToLowerInvariant() + ' after ' + $took + '.') -ForegroundColor $color
        }
    }
    if ($null -ne $script:ToolkitActivityOrigTitle) {
        try { [Console]::Title = $script:ToolkitActivityOrigTitle } catch {}
        $script:ToolkitActivityOrigTitle = $null
    }
}

function ConvertTo-ToolkitArgumentString {
    param([object]$ArgumentList)
    if ($null -eq $ArgumentList) { return '' }
    if ($ArgumentList -is [string]) { return $ArgumentList }
    $parts = New-Object System.Collections.Generic.List[string]
    foreach ($a in @($ArgumentList)) {
        $s = [string]$a
        if ($s.Length -eq 0) { $parts.Add('""'); continue }
        if ($s.IndexOfAny([char[]]@(' ', "`t", '"')) -ge 0) {
            # CommandLineToArgvW / C runtime rules: backslashes are literal unless they
            # come before a quote. Before an embedded quote they are doubled and the
            # quote is escaped; before the closing quote they are doubled.
            $sb = New-Object System.Text.StringBuilder
            [void]$sb.Append([char]34)
            $bs = 0
            foreach ($ch in $s.ToCharArray()) {
                if ($ch -eq [char]92) { $bs++; continue }
                if ($ch -eq [char]34) {
                    [void]$sb.Append([char]92, (2 * $bs) + 1)
                    [void]$sb.Append([char]34)
                    $bs = 0
                    continue
                }
                if ($bs -gt 0) { [void]$sb.Append([char]92, $bs); $bs = 0 }
                [void]$sb.Append($ch)
            }
            if ($bs -gt 0) { [void]$sb.Append([char]92, 2 * $bs) }
            [void]$sb.Append([char]34)
            $s = $sb.ToString()
        }
        $parts.Add($s)
    }
    return ($parts.ToArray() -join ' ')
}

function Get-ToolkitOemEncoding {
    try {
        $cp = [System.Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage
        return [System.Text.Encoding]::GetEncoding($cp)
    } catch {
        return [System.Text.Encoding]::Default
    }
}

function Invoke-ToolkitProcessWithActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        [Parameter(Mandatory = $false)]
        [object]$ArgumentList = $null,
        [Parameter(Mandatory = $false)]
        [string]$Label = '',
        [Parameter(Mandatory = $false)]
        [string]$LogPath = '',
        [Parameter(Mandatory = $false)]
        [ValidateRange(10, 3600)]
        [int]$HeartbeatLineSeconds = 60,
        [Parameter(Mandatory = $false)]
        [switch]$Quiet
    )
    $st = $script:ToolkitActivityState
    if ([string]::IsNullOrEmpty($Label)) { $Label = [System.IO.Path]::GetFileName($FilePath) }
    $prevLabel = $st.Label
    $prevPercent = $st.Percent
    $st.Label = $Label
    $st.Percent = -1
    Update-ToolkitActivityTaskbar

    $tmpBase = Join-Path ([System.IO.Path]::GetTempPath()) ('tk_proc_' + [Guid]::NewGuid().ToString('N'))
    $outFile = $tmpBase + '.out'
    $errFile = $tmpBase + '.err'
    $argString = ConvertTo-ToolkitArgumentString -ArgumentList $ArgumentList
    $lines = New-Object System.Collections.Generic.List[string]
    $lastPercent = -1.0
    $started = [DateTime]::UtcNow
    $exitCode = -1
    $proc = $null
    $fs = $null
    $live = Test-ToolkitActivityLiveConsole
    $percentRe = New-Object System.Text.RegularExpressions.Regex('(\d{1,3}(?:[.,]\d+)?)\s*%')
    $progressOnlyRe = New-Object System.Text.RegularExpressions.Regex('^\s*(\[[=\-\s]*\d{1,3}(?:[.,]\d+)?\s*%[=\-\s]*\]|\d{1,3}(?:[.,]\d+)?\s*%)\s*$')

    try {
        [System.IO.File]::WriteAllText($outFile, '')
        [System.IO.File]::WriteAllText($errFile, '')
        $spArgs = @{
            FilePath               = $FilePath
            NoNewWindow            = $true
            PassThru               = $true
            RedirectStandardOutput = $outFile
            RedirectStandardError  = $errFile
            ErrorAction            = 'Stop'
        }
        if (-not [string]::IsNullOrEmpty($argString)) { $spArgs['ArgumentList'] = $argString }
        $proc = Start-Process @spArgs
        $null = $proc.Handle

        $fs = [System.IO.File]::Open($outFile, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]'ReadWrite, Delete')
        $buf = New-Object byte[] 65536
        $decoder = $null
        $pending = ''
        $lastDraw = [DateTime]::MinValue
        $lastBeat = [DateTime]::UtcNow
        $done = $false
        $lastTemplate = ''

        while (-not $done) {
            $exited = $proc.HasExited
            $n = 0
            do {
                $n = $fs.Read($buf, 0, $buf.Length)
                if ($n -gt 0) {
                    if ($null -eq $decoder) {
                        $zeros = 0
                        $odd = 0
                        for ($i = 1; $i -lt $n; $i += 2) { $odd++; if ($buf[$i] -eq 0) { $zeros++ } }
                        if ($odd -gt 0 -and ($zeros / $odd) -gt 0.3) {
                            $decoder = [System.Text.Encoding]::Unicode.GetDecoder()
                        } else {
                            $decoder = (Get-ToolkitOemEncoding).GetDecoder()
                        }
                    }
                    $chars = New-Object char[] ($n + 4)
                    $c = $decoder.GetChars($buf, 0, $n, $chars, 0)
                    $pending += (New-Object string($chars, 0, $c))
                }
            } while ($n -gt 0)

            if ($pending.Length -gt 0 -and $pending[0] -eq [char]0xFEFF) { $pending = $pending.Substring(1) }

            # Complete lines end with LF. Inside a line, segments before a CR were
            # overwritten on screen by the program: they are progress, not output.
            $nl = $pending.LastIndexOf([char]10)
            if ($nl -ge 0) {
                $complete = $pending.Substring(0, $nl)
                $pending = $pending.Substring($nl + 1)
                foreach ($raw in $complete.Split([char]10)) {
                    $segs = @($raw.Split([char]13) | Where-Object { $_.Trim().Length -gt 0 })
                    if ($segs.Count -eq 0) { continue }
                    for ($j = 0; $j -lt $segs.Count; $j++) {
                        $m = $percentRe.Matches($segs[$j])
                        if ($m.Count -gt 0) {
                            $v = 0.0
                            if ([double]::TryParse($m[$m.Count - 1].Groups[1].Value.Replace(',', '.'), [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$v) -and $v -le 100) {
                                if ($j -lt $segs.Count - 1 -or $progressOnlyRe.IsMatch($segs[$j])) { $lastPercent = $v }
                            }
                        }
                    }
                    $content = $segs[$segs.Count - 1]
                    if ($progressOnlyRe.IsMatch($content)) { continue }
                    # A short line with one percent value that repeats the previous
                    # line's wording ("Verification 5% complete." then 6%, 7% ...)
                    # is progress written line by line; show it once, then only
                    # update the percent.
                    $pm = $percentRe.Matches($content)
                    if ($pm.Count -eq 1 -and $content.Trim().Length -le 100) {
                        $template = $percentRe.Replace($content.Trim(), '#')
                        $v = 0.0
                        if ([double]::TryParse($pm[0].Groups[1].Value.Replace(',', '.'), [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$v) -and $v -le 100) {
                            if ($template -eq $lastTemplate -or $segs.Count -gt 1) {
                                $lastPercent = $v
                                $lastTemplate = $template
                                continue
                            }
                            $lastTemplate = $template
                        }
                    } else {
                        $lastTemplate = ''
                    }
                    $text = $content.TrimEnd()
                    $lines.Add($text)
                    if (-not $Quiet) {
                        Clear-ToolkitActivityStatus
                        Write-Host ('  ' + $text) -ForegroundColor Gray
                    }
                }
            }
            if ($pending.Length -gt 0) {
                $segs = @($pending.Split([char]13) | Where-Object { $_.Trim().Length -gt 0 })
                if ($segs.Count -gt 0) {
                    $m = $percentRe.Matches($segs[$segs.Count - 1])
                    if ($m.Count -gt 0) {
                        $v = 0.0
                        if ([double]::TryParse($m[$m.Count - 1].Groups[1].Value.Replace(',', '.'), [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$v) -and $v -le 100) {
                            $lastPercent = $v
                        }
                    }
                }
                # Keep only the newest CR segment so the buffer stays small.
                $cr = $pending.LastIndexOf([char]13)
                if ($cr -gt 0 -and $cr -lt $pending.Length - 1) { $pending = $pending.Substring($cr) }
            }

            $now = [DateTime]::UtcNow
            if ($lastPercent -ge 0) { $st.Percent = [int][Math]::Floor($lastPercent) }
            Update-ToolkitActivityTaskbar
            if ($live) {
                if (($now - $lastDraw).TotalMilliseconds -ge 250) {
                    Write-ToolkitActivityStatus -Text $Label -Percent $lastPercent
                    $lastDraw = $now
                }
            } elseif (($now - $lastBeat).TotalSeconds -ge $HeartbeatLineSeconds) {
                $msg = '  ... ' + $Label + ' still running (' + (Format-ToolkitDuration -Duration ($now - $started))
                if ($lastPercent -ge 0) { $msg += ', ' + $lastPercent.ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture) + '%' }
                Write-Host ($msg + ')') -ForegroundColor DarkGray
                $lastBeat = $now
            }

            if ($exited) {
                $done = $true
            } else {
                Start-Sleep -Milliseconds 200
            }
        }

        if ($pending.Trim().Length -gt 0) {
            $segs = @($pending.Split([char]13) | Where-Object { $_.Trim().Length -gt 0 })
            if ($segs.Count -gt 0 -and -not $progressOnlyRe.IsMatch($segs[$segs.Count - 1])) {
                $text = $segs[$segs.Count - 1].TrimEnd()
                $lines.Add($text)
                if (-not $Quiet) { Clear-ToolkitActivityStatus; Write-Host ('  ' + $text) -ForegroundColor Gray }
            }
        }

        $proc.WaitForExit()
        # Never turn an unreadable exit code into 0 (success): keep -1 instead
        $ec = $proc.ExitCode
        if ($null -ne $ec) { $exitCode = [int]$ec }
    } finally {
        Clear-ToolkitActivityStatus
        if ($null -ne $fs) { try { $fs.Dispose() } catch {} }
        # Ctrl+C reaches the program too; give it a moment to exit, so its redirected
        # output files are no longer open and can be deleted below.
        if ($null -ne $proc -and -not $proc.HasExited) {
            try { [void]$proc.WaitForExit(3000) } catch {}
        }
        if ($null -ne $proc -and -not $proc.HasExited) {
            Write-Host ('[WARN] ' + $Label + ' is still running in the background (process id ' + $proc.Id + '). Let it finish before running repairs again.') -ForegroundColor Yellow
        }
        $errText = ''
        try {
            if (Test-Path -LiteralPath $errFile) {
                $errText = [System.IO.File]::ReadAllText($errFile, (Get-ToolkitOemEncoding))
            }
        } catch {}
        if (-not [string]::IsNullOrEmpty($LogPath)) {
            try {
                $logLines = New-Object System.Collections.Generic.List[string]
                $logLines.Add('Command : ' + $FilePath + ' ' + $argString)
                $logLines.Add('Started : ' + $started.ToLocalTime().ToString('yyyy-MM-dd HH:mm:ss'))
                foreach ($l in $lines) { $logLines.Add($l) }
                if ($errText.Trim().Length -gt 0) { $logLines.Add('--- stderr ---'); $logLines.Add($errText.TrimEnd()) }
                $logLines.Add('ExitCode: ' + $exitCode)
                [System.IO.File]::AppendAllLines($LogPath, [string[]]$logLines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
            } catch {}
        }
        foreach ($f in @($outFile, $errFile)) {
            try { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue } catch {}
        }
        $st.Label = $prevLabel
        if ($lastPercent -lt 0) { $st.Percent = $prevPercent }
    }

    $errLines = @()
    if ($errText.Trim().Length -gt 0) {
        $errLines = @($errText -split "`r?`n" | Where-Object { $_.Trim().Length -gt 0 })
        if (-not $Quiet) {
            foreach ($e in $errLines) { Write-Host ('  ' + $e) -ForegroundColor Yellow }
        }
    }
    $duration = [DateTime]::UtcNow - $started
    return [PSCustomObject]@{
        ExitCode    = $exitCode
        Output      = [string[]]$lines.ToArray()
        ErrorOutput = [string[]]$errLines
        LastPercent = $lastPercent
        Duration    = $duration
        DurationText = (Format-ToolkitDuration -Duration $duration)
    }
}
# <<< COMPONENT components/shared/Toolkit-Activity.ps1

# >>> COMPONENT components/shared/Toolkit-Confirm.ps1
# ============================================================================
# Component : Toolkit-Confirm
# Version   : 1.0.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: optional console/Toolkit-Activity.ps1 (title and taskbar show
#             WAITING FOR INPUT while the prompt is open)
# Purpose   : Typed-word confirmation for actions that could cause problems on
#             the system (repairs, reboots, policy or firmware changes, Sysprep,
#             BitLocker suspension). The operator must type a caller-chosen word
#             such as REPAIR or RESTART and press ENTER. A single stray key,
#             ENTER on its own, or a timeout never confirms.
#               Read-ToolkitTypedConfirmation - returns $true or $false
#
# Rules
#   - Returns a plain [bool]. $true only when the typed text equals -Word
#     (case-insensitive, surrounding spaces ignored).
#   - ESC, an empty ENTER, a timeout, or -MaxAttempts wrong answers return
#     $false. Ctrl+C keeps its normal meaning (stops the script).
#   - Non-interactive runs (-NonInteractive $true, TOOLKIT_NONINTERACTIVE=1,
#     redirected input, no console) return $false, so unattended runs skip
#     risky steps by default. To pre-approve one step in an unattended run, set
#     the environment variable TOOLKIT_CONFIRM to the same word before starting
#     the tool (for example: set TOOLKIT_CONFIRM=REPAIR). Only that word is
#     approved; any other risky step is still skipped.
#   - Keys typed before the prompt appeared are discarded first, so type-ahead
#     cannot answer it.
#   - The prompt and the outcome are written with Write-Host, so they appear in
#     the log, the transcript and the scrollback replay. The typed text itself
#     is echoed on screen only.
# ============================================================================
Set-StrictMode -Version 2.0

function Test-ToolkitConfirmConsole {
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { return $false }
    try {
        if (-not [Environment]::UserInteractive) { return $false }
        if ([Console]::IsInputRedirected) { return $false }
        [void][Console]::KeyAvailable
        return $true
    } catch {
        return $false
    }
}

function Read-ToolkitTypedConfirmation {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidatePattern('^[A-Za-z0-9]{3,24}$')]
        [string]$Word,

        [Parameter(Mandatory = $true)]
        [Alias('Action')]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [string[]]$Details = @(),

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 3600)]
        [int]$TimeoutSeconds = 300,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 10)]
        [int]$MaxAttempts = 3,

        [Parameter(Mandatory = $false)]
        [bool]$NonInteractive = $false
    )

    $wordUpper = $Word.ToUpperInvariant()
    $rule = '----------------------------------------------------------------------------'

    $interactive = (-not $NonInteractive) -and (Test-ToolkitConfirmConsole)
    if (-not $interactive) {
        $pre = [string]$env:TOOLKIT_CONFIRM
        if (-not [string]::IsNullOrWhiteSpace($pre) -and $pre.Trim().ToUpperInvariant() -eq $wordUpper) {
            Write-Host ('[CONFIRMED] ' + $Prompt + ' (pre-approved: TOOLKIT_CONFIRM=' + $wordUpper + ')') -ForegroundColor Yellow
            return $true
        }
        Write-Host ('[SKIPPED] ' + $Prompt) -ForegroundColor Yellow
        Write-Host ('          This step needs the typed word ' + $wordUpper + ' and the run is non-interactive.') -ForegroundColor Yellow
        Write-Host ('          To allow it unattended, set TOOLKIT_CONFIRM=' + $wordUpper + ' before starting the tool.') -ForegroundColor Yellow
        return $false
    }

    Write-Host ''
    Write-Host $rule -ForegroundColor Yellow
    Write-Host ' CONFIRMATION REQUIRED' -ForegroundColor Yellow
    Write-Host (' ' + $Prompt) -ForegroundColor White
    foreach ($d in @($Details)) {
        if (-not [string]::IsNullOrWhiteSpace($d)) { Write-Host ('   - ' + $d) -ForegroundColor Gray }
    }
    Write-Host $rule -ForegroundColor Yellow

    $waitCmd = Get-Command -Name Set-ToolkitActivityWaiting -CommandType Function -ErrorAction SilentlyContinue
    if ($null -ne $waitCmd) { try { Set-ToolkitActivityWaiting -Waiting $true } catch {} }
    try {
        return (Read-ToolkitConfirmAttempts -WordUpper $wordUpper -Prompt $Prompt -TimeoutSeconds $TimeoutSeconds -MaxAttempts $MaxAttempts)
    } finally {
        if ($null -ne $waitCmd) { try { Set-ToolkitActivityWaiting -Waiting $false } catch {} }
    }
}

function Read-ToolkitConfirmAttempts {
    param(
        [string]$WordUpper,
        [string]$Prompt,
        [int]$TimeoutSeconds,
        [int]$MaxAttempts
    )
    $attempt = 0
    while ($attempt -lt $MaxAttempts) {
        $attempt++
        $hint = ' Type ' + $wordUpper + ' and press ENTER to continue. ESC or ENTER alone cancels'
        if ($TimeoutSeconds -gt 0) { $hint += ' (cancels after ' + $TimeoutSeconds + 's)' }
        Write-Host ($hint + '.') -ForegroundColor Yellow
        $answer = Read-ToolkitConfirmLine -TimeoutSeconds $TimeoutSeconds -Label ('Type ' + $wordUpper + ': ')
        if ($null -eq $answer) {
            Write-Host '[CANCELLED] No confirmation given. The step was skipped.' -ForegroundColor Yellow
            return $false
        }
        $clean = $answer.Trim()
        if ($clean.Length -eq 0) {
            Write-Host '[CANCELLED] Nothing was typed. The step was skipped.' -ForegroundColor Yellow
            return $false
        }
        if ($clean.ToUpperInvariant() -eq $wordUpper) {
            Write-Host ('[CONFIRMED] ' + $Prompt) -ForegroundColor Green
            return $true
        }
        $left = $MaxAttempts - $attempt
        if ($left -gt 0) {
            Write-Host ('[WARN] That does not match ' + $wordUpper + '. ' + $left + ' attempt(s) left.') -ForegroundColor Yellow
        }
    }
    Write-Host '[CANCELLED] The word did not match. The step was skipped.' -ForegroundColor Yellow
    return $false
}

# Reads one line with ESC-to-cancel and an optional timeout. Returns the typed
# text, or $null on ESC / timeout. Falls back to Read-Host when the console key
# APIs are not available (for example in the PowerShell ISE).
function Read-ToolkitConfirmLine {
    param(
        [int]$TimeoutSeconds = 0,
        [string]$Label = '> '
    )
    try {
        while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
    } catch {
        try { return [string](Read-Host $Label.TrimEnd(':', ' ')) } catch { return $null }
    }

    [Console]::Write($Label)
    $sb = New-Object System.Text.StringBuilder
    $deadline = $null
    if ($TimeoutSeconds -gt 0) { $deadline = (Get-Date).AddSeconds($TimeoutSeconds) }
    while ($true) {
        if (-not [Console]::KeyAvailable) {
            if ($null -ne $deadline -and (Get-Date) -ge $deadline) {
                [Console]::WriteLine('')
                return $null
            }
            Start-Sleep -Milliseconds 50
            continue
        }
        $k = [Console]::ReadKey($true)
        if ($k.Key -eq [ConsoleKey]::Enter) {
            [Console]::WriteLine('')
            return $sb.ToString()
        }
        if ($k.Key -eq [ConsoleKey]::Escape) {
            [Console]::WriteLine('')
            return $null
        }
        if ($k.Key -eq [ConsoleKey]::Backspace) {
            if ($sb.Length -gt 0) {
                [void]$sb.Remove($sb.Length - 1, 1)
                [Console]::Write(([string][char]8 + ' ' + [string][char]8))
            }
            continue
        }
        $ch = $k.KeyChar
        if ([int]$ch -ge 32 -and [int]$ch -lt 127 -and $sb.Length -lt 64) {
            [void]$sb.Append($ch)
            [Console]::Write([string]$ch)
        }
    }
}
# <<< COMPONENT components/shared/Toolkit-Confirm.ps1

# >>> COMPONENT components/shared/Toolkit-MemoryCheck.ps1
# ============================================================================
# Component : Toolkit-MemoryCheck
# Version   : 1.0.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: nothing (read-only)
# Purpose   : Free-RAM check before a tool starts heavy work. It WARNS and
#             returns an object; it never blocks or exits. The caller decides
#             what to do with the result.
#               Get-ToolkitMemoryStatus - available / total physical memory and
#                                         available commit, in MB
#               Test-ToolkitFreeMemory  - compare with a minimum (and optional
#                                         recommended) value and print one line
#
# Data source: Win32_OperatingSystem (FreePhysicalMemory = physical memory
# "currently unused and available", TotalVisibleMemorySize, and
# FreeVirtualMemory = virtual memory currently unused and available). WMI
# reports all three in kilobytes. Fallbacks: Get-WmiObject (Windows PowerShell 5.1) and
# Microsoft.VisualBasic.Devices.ComputerInfo.
#
# Thresholds are per tool. The values in README.md are toolkit guidance from
# testing, not Microsoft-published requirements (Windows 11 itself requires
# 4 GB of installed RAM).
# ============================================================================
Set-StrictMode -Version 2.0

function Get-ToolkitMemoryStatus {
    [CmdletBinding()]
    param()
    $result = [ordered]@{
        FreeMB        = -1
        TotalMB       = -1
        FreePercent   = -1
        CommitFreeMB  = -1
        Source        = ''
        Error         = ''
    }

    $os = $null
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -OperationTimeoutSec 20 -ErrorAction Stop
        $result.Source = 'Win32_OperatingSystem (CIM)'
    } catch {
        $result.Error = $_.Exception.Message
        if (Get-Command -Name Get-WmiObject -ErrorAction SilentlyContinue) {
            try {
                $os = Get-WmiObject -Class Win32_OperatingSystem -ErrorAction Stop
                $result.Source = 'Win32_OperatingSystem (WMI)'
                $result.Error = ''
            } catch {
                $result.Error = $_.Exception.Message
            }
        }
    }

    if ($null -ne $os) {
        try {
            $result.FreeMB  = [int64][Math]::Floor([double]$os.FreePhysicalMemory / 1024)
            $result.TotalMB = [int64][Math]::Floor([double]$os.TotalVisibleMemorySize / 1024)
            $p = $os.PSObject.Properties['FreeVirtualMemory']
            if ($null -ne $p -and $null -ne $p.Value) {
                $result.CommitFreeMB = [int64][Math]::Floor([double]$p.Value / 1024)
            }
        } catch {
            $result.Error = $_.Exception.Message
            $result.FreeMB = -1
        }
    }

    if ($result.FreeMB -lt 0 -or $result.TotalMB -le 0) {
        try {
            Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction Stop
            $ci = New-Object Microsoft.VisualBasic.Devices.ComputerInfo
            $result.FreeMB  = [int64][Math]::Floor([double]$ci.AvailablePhysicalMemory / 1MB)
            $result.TotalMB = [int64][Math]::Floor([double]$ci.TotalPhysicalMemory / 1MB)
            $result.Source  = 'Microsoft.VisualBasic.Devices.ComputerInfo'
            $result.Error   = ''
        } catch {
            if ([string]::IsNullOrEmpty($result.Error)) { $result.Error = $_.Exception.Message }
        }
    }

    if ($result.FreeMB -ge 0 -and $result.TotalMB -gt 0) {
        $result.FreePercent = [int][Math]::Round(100.0 * $result.FreeMB / $result.TotalMB)
    }
    return [PSCustomObject]$result
}

function Test-ToolkitFreeMemory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(64, 1048576)]
        [int]$MinimumMB,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 1048576)]
        [int]$RecommendedMB = 0,

        [Parameter(Mandatory = $false)]
        [string]$Purpose = 'this tool',

        [Parameter(Mandatory = $false)]
        [switch]$Quiet
    )
    $st = Get-ToolkitMemoryStatus
    $rec = [Math]::Max($RecommendedMB, $MinimumMB)

    $level = 'OK'
    $met = $true
    $msg = ''
    if ($st.FreeMB -lt 0) {
        $level = 'Unknown'
        $why = ([string]$st.Error -split "`r?`n")[0]
        $msg = 'Free memory could not be read (' + $why + '); continuing without the memory check.'
    } elseif ($st.TotalMB -lt $MinimumMB) {
        $level = 'BelowMinimum'
        $met = $false
        $msg = 'This PC has ' + $st.TotalMB + ' MB of RAM in total, less than the ' + $MinimumMB + ' MB that ' + $Purpose + ' needs. It may run very slowly or fail.'
    } elseif ($st.FreeMB -lt $MinimumMB) {
        $level = 'BelowMinimum'
        $met = $false
        $msg = 'Only ' + $st.FreeMB + ' MB of ' + $st.TotalMB + ' MB RAM is free; ' + $Purpose + ' needs at least ' + $MinimumMB + ' MB. Close other programs (browsers, games, virtual machines) or restart, then run it again.'
    } elseif ($st.FreeMB -lt $rec) {
        $level = 'Low'
        $msg = [string]$st.FreeMB + ' MB of ' + $st.TotalMB + ' MB RAM is free, below the ' + $rec + ' MB recommended for ' + $Purpose + '. It will run but may be slow.'
    } else {
        $msg = [string]$st.FreeMB + ' MB of ' + $st.TotalMB + ' MB RAM is free (minimum ' + $MinimumMB + ' MB).'
    }

    if (-not $Quiet) {
        switch ($level) {
            'OK'           { Write-Host ('[PASS] Memory: ' + $msg) -ForegroundColor Green }
            'Low'          { Write-Host ('[WARN] Memory: ' + $msg) -ForegroundColor Yellow }
            'BelowMinimum' { Write-Host ('[WARN] Memory: ' + $msg) -ForegroundColor Yellow }
            default        { Write-Host ('[INFO] Memory: ' + $msg) -ForegroundColor Gray }
        }
    }

    return [PSCustomObject]@{
        FreeMB        = $st.FreeMB
        TotalMB       = $st.TotalMB
        CommitFreeMB  = $st.CommitFreeMB
        MinimumMB     = $MinimumMB
        RecommendedMB = $rec
        Met           = $met
        Level         = $level
        Message       = $msg
        Source        = $st.Source
    }
}
# <<< COMPONENT components/shared/Toolkit-MemoryCheck.ps1

# >>> COMPONENT components/shared/Toolkit-Log.ps1
# ============================================================================
# Component : Toolkit-Log
# Version   : 1.1.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: nothing
# Purpose   : Very verbose run log kept in a folder next to the script, never shown
#             in the terminal. Opt-out with $env:TOOLKIT_NO_LOG = '1' (/NoLog).
#             Folder: <PreferredDir>\logs (the script's own folder) and nowhere else;
#             when it cannot be written, logging is off and one warning line says so.
#             Per run: <Prefix>_Debug_<computer>_<time>.log (every trace line) and
#             <Prefix>_Transcript_<computer>_<time>.log (what the terminal showed).
#             The newest 20 runs per prefix are kept, older ones are deleted.
#               Initialize-ToolkitLog   - create the log, write the environment
#                                         snapshot, start the transcript, return the path
#               Write-ToolkitLog        - console line (Write-Host, colored) + log line
#               Write-ToolkitDebugOnly  - log line only (kept for older callers)
#               Write-ToolkitTrace      - log line only, with a category and the time
#                                         since the run started: Write-ToolkitTrace 'REG' '...'
#               Write-ToolkitError      - log an error record in full (type, message,
#                                         inner exceptions, script stack); log only
#               Get-ToolkitLogPath      - the current debug log path ('' when logging is off)
#               Stop-ToolkitLog         - footer with exit code and duration + Stop-Transcript
#             Call Stop-ToolkitLog BEFORE Exit-ToolkitAltBuffer so the replayed
#             output is not written to the transcript a second time.
# Source    : Write-ToolkitLog.ps1 from the Audit Mode / Sysprep repo, v3.1.0.
#             1.0.1: Start-Transcript uses -LiteralPath (a folder name with [ or ] is
#             read as a wildcard with -Path).
#             1.1.0: script-folder-only logging, environment snapshot, Write-ToolkitTrace,
#             Write-ToolkitError, rotation. The %PUBLIC% and %TEMP% fallbacks are gone.
# ============================================================================
Set-StrictMode -Version 2.0

$script:ToolkitLogPath        = ''
$script:ToolkitTranscriptPath = ''
$script:ToolkitTranscriptOn   = $false
$script:ToolkitLogStartUtc    = [DateTime]::UtcNow
$script:ToolkitUtf8NoBom      = New-Object System.Text.UTF8Encoding($false)
$script:ToolkitLogKeepRuns    = 20

function Add-ToolkitLogLine {
    param([string]$Level, [string]$Message)
    if ([string]::IsNullOrWhiteSpace($script:ToolkitLogPath)) { return }
    try {
        $ts = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss.fff')
        $line = '[' + $ts + '] '
        if (-not [string]::IsNullOrEmpty($Level)) { $line += '[' + $Level + '] ' }
        [System.IO.File]::AppendAllText($script:ToolkitLogPath, ($line + $Message + [Environment]::NewLine), $script:ToolkitUtf8NoBom)
    } catch {}
}

function Remove-ToolkitOldLogs {
    # Runs before the new log exists: keep one fewer so the total after this run is the limit.
    param([string]$Dir, [string]$Prefix)
    try {
        foreach ($kind in @('_Debug_', '_Transcript_')) {
            $files = @(Get-ChildItem -LiteralPath $Dir -Filter ($Prefix + $kind + '*.log') -File -ErrorAction Stop | Sort-Object LastWriteTime -Descending)
            if ($files.Count -gt ($script:ToolkitLogKeepRuns - 1)) {
                foreach ($f in @($files | Select-Object -Skip ($script:ToolkitLogKeepRuns - 1))) {
                    try { [System.IO.File]::Delete($f.FullName) } catch {}
                }
            }
        }
    } catch {}
}

function Write-ToolkitEnvironmentSnapshot {
    # Everything a support engineer asks for first, written once at the start of the log.
    # Every read is guarded: a failing read becomes a line, never an error.
    $snap = {
        param([string]$Name, [scriptblock]$Read)
        $v = ''
        try { $v = [string](& $Read) } catch { $v = '(unavailable: ' + $_.Exception.Message + ')' }
        Add-ToolkitLogLine 'ENV' ($Name.PadRight(16) + ': ' + $v)
    }
    & $snap 'Tool' { $env:TOOL_NAME + ' ' + $env:TOOL_VERSION + ' (' + $env:TOOLKIT_LAUNCHER_VERSION + ')' }
    & $snap 'Script' { $env:SCRIPT_PATH }
    & $snap 'Arguments' { $env:TK_FWD + ' ' + $env:TOOLKIT_TOOL_ARGS }
    & $snap 'Process' { 'PID ' + $PID + ' | ' + [Diagnostics.Process]::GetCurrentProcess().ProcessName + ' | 64BitProcess=' + [Environment]::Is64BitProcess + ' | 64BitOS=' + [Environment]::Is64BitOperatingSystem }
    & $snap 'PowerShell' { $PSVersionTable.PSVersion.ToString() + ' (' + $PSVersionTable.PSEdition + ') CLR ' + [Environment]::Version }
    & $snap 'Language mode' { $ExecutionContext.SessionState.LanguageMode }
    & $snap 'Execution policy' { (Get-ExecutionPolicy -List | ForEach-Object { [string]$_.Scope + '=' + [string]$_.ExecutionPolicy }) -join ', ' }
    & $snap 'Culture' { [Globalization.CultureInfo]::CurrentCulture.Name + ' | UI ' + [Globalization.CultureInfo]::CurrentUICulture.Name + ' | OEM CP ' + [Console]::OutputEncoding.CodePage }
    & $snap 'User' { $env:USERDOMAIN + '\' + $env:USERNAME + ' | SID ' + [Security.Principal.WindowsIdentity]::GetCurrent().User.Value }
    & $snap 'Elevated' { (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
    & $snap 'Console' { 'WT_SESSION=' + $(if ($env:WT_SESSION) { 'yes' } else { 'no' }) + ' | input redirected=' + [Console]::IsInputRedirected + ' | output redirected=' + [Console]::IsOutputRedirected + ' | window ' + $Host.UI.RawUI.WindowSize.Width + 'x' + $Host.UI.RawUI.WindowSize.Height }
    & $snap 'Windows' {
        $k = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop
        [string]$k.ProductName + ' ' + [string]$k.DisplayVersion + ' build ' + [string]$k.CurrentBuildNumber + '.' + [string]$k.UBR + ' (' + [string]$k.EditionID + ', ' + [string]$k.InstallationType + ')'
    }
    & $snap 'Memory' {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        'free ' + [math]::Round($os.FreePhysicalMemory / 1024) + ' MB of ' + [math]::Round($os.TotalVisibleMemorySize / 1024) + ' MB | last boot ' + $os.LastBootUpTime
    }
    & $snap 'System drive' {
        $d = New-Object System.IO.DriveInfo($env:SystemDrive)
        $env:SystemDrive + ' free ' + [math]::Round($d.AvailableFreeSpace / 1GB, 1) + ' GB of ' + [math]::Round($d.TotalSize / 1GB, 1) + ' GB (' + $d.DriveFormat + ')'
    }
    & $snap 'Log folder' { [System.IO.Path]::GetDirectoryName($script:ToolkitLogPath) }
    & $snap 'Environment' {
        (Get-ChildItem Env: | Where-Object { $_.Name -like 'TOOLKIT_*' -or $_.Name -like 'TOOL_*' -or $_.Name -in @('SCRIPT_DIR', 'PS5_EXE', 'PROCESSOR_ARCHITECTURE', 'PROCESSOR_ARCHITEW6432') } | Sort-Object Name | ForEach-Object { $_.Name + '=' + $_.Value }) -join ' | '
    }
    & $snap 'Modules' { (Get-Module | ForEach-Object { $_.Name + ' ' + $_.Version }) -join ', ' }
}

function Initialize-ToolkitLog {
    param(
        [Parameter(Mandatory = $false)]
        [string]$PreferredDir = '',
        [Parameter(Mandatory = $false)]
        [string]$Prefix = 'Toolkit',
        [Parameter(Mandatory = $false)]
        [string]$FallbackFolderName = ''
    )
    # $FallbackFolderName is accepted so existing callers keep working; it is no longer used.
    $script:ToolkitLogStartUtc = [DateTime]::UtcNow
    if ($env:TOOLKIT_NO_LOG -eq '1') {
        $script:ToolkitLogPath = ''
        return ''
    }
    if ([string]::IsNullOrWhiteSpace($PreferredDir)) { $PreferredDir = [string]$env:SCRIPT_DIR }
    if ([string]::IsNullOrWhiteSpace($PreferredDir)) { $PreferredDir = (Get-Location).Path }

    $logDir = Join-Path $PreferredDir 'logs'
    try {
        if (-not (Test-Path -LiteralPath $logDir)) {
            [void][System.IO.Directory]::CreateDirectory($logDir)
        }
        $probe = Join-Path $logDir ('.write_test_' + [Guid]::NewGuid().ToString('N'))
        [System.IO.File]::WriteAllText($probe, 'ok', $script:ToolkitUtf8NoBom)
        Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
    } catch {
        $script:ToolkitLogPath = ''
        Write-Host ('[WARN] Logging is off: the folder ' + $logDir + ' cannot be written (' + $_.Exception.Message + '). Copy the script to a writable folder to keep a log.') -ForegroundColor Yellow
        return ''
    }

    $stamp = (Get-Date).ToString('yyyyMMdd_HHmmss')
    $comp  = if ([string]::IsNullOrWhiteSpace($env:COMPUTERNAME)) { 'LOCALHOST' } else { $env:COMPUTERNAME }
    Remove-ToolkitOldLogs -Dir $logDir -Prefix $Prefix
    $script:ToolkitLogPath        = Join-Path $logDir ($Prefix + '_Debug_' + $comp + '_' + $stamp + '.log')
    $script:ToolkitTranscriptPath = Join-Path $logDir ($Prefix + '_Transcript_' + $comp + '_' + $stamp + '.log')

    $header = @(
        '============================================================================',
        ('Session Start : ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss zzz')),
        ('Computer      : ' + $comp),
        ('Debug log     : very verbose, written here only, never shown in the terminal'),
        '============================================================================'
    )
    try {
        [System.IO.File]::WriteAllLines($script:ToolkitLogPath, $header, $script:ToolkitUtf8NoBom)
    } catch {
        $script:ToolkitLogPath = ''
        return ''
    }
    Write-ToolkitEnvironmentSnapshot

    try {
        Start-Transcript -LiteralPath $script:ToolkitTranscriptPath -Force -ErrorAction Stop | Out-Null
        $script:ToolkitTranscriptOn = $true
    } catch {
        $script:ToolkitTranscriptOn = $false
        Add-ToolkitLogLine 'WARN' ('Transcript did not start: ' + $_.Exception.Message)
    }

    return $script:ToolkitLogPath
}

function Get-ToolkitLogPath {
    return $script:ToolkitLogPath
}

function Write-ToolkitDebugOnly {
    param(
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Message = ''
    )
    Add-ToolkitLogLine 'DEBUG' $Message
}

function Write-ToolkitTrace {
    # Log only. Category is a short upper-case word (CMD, REG, WMI, STEP, NET ...); the
    # number is milliseconds since the run started, so slow steps stand out.
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [string]$Category,
        [Parameter(Mandatory = $false, Position = 1)]
        [AllowEmptyString()]
        [string]$Message = ''
    )
    if ([string]::IsNullOrWhiteSpace($script:ToolkitLogPath)) { return }
    $ms = [int64]([DateTime]::UtcNow - $script:ToolkitLogStartUtc).TotalMilliseconds
    Add-ToolkitLogLine 'TRACE' ('+' + $ms + 'ms ' + $Category + ' ' + $Message)
}

function Write-ToolkitError {
    # Log only: the whole error, so the terminal can stay short.
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        $ErrorRecord,
        [Parameter(Mandatory = $false, Position = 1)]
        [string]$Context = ''
    )
    if ([string]::IsNullOrWhiteSpace($script:ToolkitLogPath)) { return }
    try {
        $ex = $null
        if ($ErrorRecord -is [System.Management.Automation.ErrorRecord]) { $ex = $ErrorRecord.Exception } else { $ex = $ErrorRecord }
        Add-ToolkitLogLine 'ERROR' ($Context + ' ' + $ex.GetType().FullName + ': ' + $ex.Message)
        if ($ErrorRecord -is [System.Management.Automation.ErrorRecord]) {
            Add-ToolkitLogLine 'ERROR' ('  at ' + $ErrorRecord.InvocationInfo.PositionMessage.Replace([Environment]::NewLine, ' | '))
            if ($ErrorRecord.ScriptStackTrace) { Add-ToolkitLogLine 'ERROR' ('  stack ' + $ErrorRecord.ScriptStackTrace.Replace([Environment]::NewLine, ' | ')) }
        }
        $inner = $ex.InnerException
        $depth = 0
        while ($null -ne $inner -and $depth -lt 8) {
            Add-ToolkitLogLine 'ERROR' ('  inner ' + $inner.GetType().FullName + ': ' + $inner.Message)
            $inner = $inner.InnerException
            $depth++
        }
    } catch {}
}

function Write-ToolkitLog {
    param(
        [Parameter(Mandatory = $false, Position = 0)]
        [AllowEmptyString()]
        [string]$Message = '',
        [Parameter(Mandatory = $false, Position = 1)]
        [string]$Color = 'White'
    )
    try {
        if ([string]::IsNullOrEmpty($Message)) {
            Write-Host ''
        } else {
            Write-Host $Message -ForegroundColor $Color
        }
    } catch {
        Write-Host $Message
    }
    Add-ToolkitLogLine '' $Message
}

function Stop-ToolkitLog {
    param(
        [Parameter(Mandatory = $false)]
        [int]$ExitCode = 0
    )
    if (-not [string]::IsNullOrWhiteSpace($script:ToolkitLogPath)) {
        $secs = [math]::Round(([DateTime]::UtcNow - $script:ToolkitLogStartUtc).TotalSeconds, 1)
        Add-ToolkitLogLine '' ('Session End | ExitCode=' + $ExitCode + ' | ' + $secs + ' s')
    }
    if ($script:ToolkitTranscriptOn) {
        try { Stop-Transcript | Out-Null } catch {}
        $script:ToolkitTranscriptOn = $false
    }
}
# <<< COMPONENT components/shared/Toolkit-Log.ps1

# >>> COMPONENT components/SecureBoot-Common.ps1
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
# <<< COMPONENT components/SecureBoot-Common.ps1

# >>> COMPONENT components/SecureBoot-Enroll.ps1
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
# <<< COMPONENT components/SecureBoot-Enroll.ps1

# >>> COMPONENT components/SecureBoot-Entry.ps1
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
# <<< COMPONENT components/SecureBoot-Entry.ps1

Invoke-SbTool -Track 'Compat' -Kind 'Update'
