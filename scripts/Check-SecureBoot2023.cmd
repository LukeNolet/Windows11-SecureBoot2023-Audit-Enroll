@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: Version: 1.0.0

set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$dbBytes = (Get-SecureBootUEFI -Name db).Bytes; " ^
  "$dbText  = [System.Text.Encoding]::ASCII.GetString($dbBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbBytes); " ^
  "$has2023 = $dbText -match 'Windows UEFI CA 2023'; " ^
  "Write-Host ('Windows UEFI CA 2023 Present: ' + $has2023)"
pause
