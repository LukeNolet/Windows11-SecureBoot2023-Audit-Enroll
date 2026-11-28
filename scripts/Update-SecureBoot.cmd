@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: Version: 1.0.0

set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$sbPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'; " ^
  "New-ItemProperty -Path $sbPath -Name 'AvailableUpdates' -Value 0x40 -PropertyType DWord -Force | Out-Null"
schtasks /run /tn "\Microsoft\Windows\PI\Secure-Boot-Update" >nul 2>&1
pause
