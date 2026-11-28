@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: Version: 1.1.0

set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"

choice /C YN /N /M "Suspend BitLocker on %SystemDrive% now? [Y/N]: "
if not errorlevel 2 manage-bde -protectors -disable %SystemDrive% -rc 0 >nul

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$sbPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'; " ^
  "$curProp = Get-ItemProperty -Path $sbPath -Name 'AvailableUpdates' -ErrorAction SilentlyContinue; " ^
  "$cur = if ($null -ne $curProp) { $curProp.AvailableUpdates } else { $null }; " ^
  "$newVal = if ($null -ne $cur) { ([int]$cur) -bor 0x40 } else { 0x40 }; " ^
  "New-ItemProperty -Path $sbPath -Name 'AvailableUpdates' -Value $newVal -PropertyType DWord -Force | Out-Null"
schtasks /run /tn "\Microsoft\Windows\PI\Secure-Boot-Update" >nul 2>&1
pause
