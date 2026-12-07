@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: ============================================================================
:: Windows 11 System Repair Toolkit (Main, 25H2 and newer)
:: File    : windows11_repair.cmd
:: Version : 2.3.0
:: Target  : Windows 11 25H2 and newer (Build 26200+); hands off to windows_repair_compat.cmd on older builds
:: Runtime : PowerShell 7.x if installed, else Windows PowerShell 5.1 (/ForcePS5)
:: Usage   : windows11_repair.cmd [switches] [script-to-wrap [args]]   (/? for help)
:: ============================================================================
:: ---- TOOL CONFIG (read by the shared launcher block below) ---------------
set "TOOL_NAME=Windows 11 System Repair Toolkit - Main, 25H2 and newer"
set "TOOL_VERSION=2.3.0"
set "TOOL_TITLE=Windows 11 System Repair Toolkit (25H2+)"
set "TOOL_ADMIN_REASON=Administrator rights are needed to run DISM and SFC, read the servicing state,"
set "TOOL_ADMIN_REASON2=and schedule a restart when you confirm one."
set "TOOL_UAC_DEFAULT=N"
set "TOOL_SWITCHES="
set "TOOL_ALLOW_POSITIONAL=1"
set "TOOL_PS5_ONLY=0"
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
:: Map the shared TOOLKIT_* variables to the names this payload reads.
:: Drag-and-drop wrapper: the first non-switch argument is a script to run with QuickEdit off.
set "WRAP_TARGET=%TOOLKIT_POSITIONAL1%"
set "WRAP_ARGS=%TOOLKIT_POSITIONAL_REST%"
goto :eof

#===PS1_START===
if ($PSVersionTable.PSVersion -lt [version]'5.1') { Write-Host '[ERROR] Windows PowerShell 5.1 or PowerShell 7 is required. On Windows 10 1507 or 1511, install Windows Management Framework 5.1 first.'; exit 1 }
<#
.SYNOPSIS
    Windows 11 System Repair Toolkit, main edition (Windows 11 25H2 and newer, build 26200+).
.DESCRIPTION
    Pre-flight checks, then DISM CheckHealth, ScanHealth, RestoreHealth and sfc /scannow.
    On builds older than 26200 it hands off to windows_repair_compat.cmd in the same folder.
    Changes to the system need a typed word (REPAIR, RESTART, CONTINUE).
    Progress: step lines, a live status line, a window-title heartbeat and taskbar progress.
    Exit codes: 0 OK, 1 error, 2 stopped by a check or not confirmed, 3 DISM failed,
    4 SFC could not repair every file.
#>
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

# ============================================================================
# Shared components
# ============================================================================
# Each block is an unchanged copy of modular/lib/components/<file>, which comes from
# github.com/LukeNolet/Powershell-sub-components-. Refresh with: node tools/sync-components.mjs
# >>> COMPONENT modular/lib/components/Toolkit-ScrollbackReplay.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-ScrollbackReplay.ps1

# >>> COMPONENT modular/lib/components/Toolkit-SessionGuards.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-SessionGuards.ps1

# >>> COMPONENT modular/lib/components/Toolkit-Activity.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-Activity.ps1

# >>> COMPONENT modular/lib/components/Toolkit-Confirm.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-Confirm.ps1

# >>> COMPONENT modular/lib/components/Toolkit-MemoryCheck.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-MemoryCheck.ps1

# >>> COMPONENT modular/lib/components/Toolkit-SafeHelpers.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-SafeHelpers.ps1

# >>> COMPONENT modular/lib/components/Toolkit-OsInfo.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-OsInfo.ps1

# >>> COMPONENT modular/lib/components/Toolkit-PendingReboot.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-PendingReboot.ps1

# >>> COMPONENT modular/lib/components/Toolkit-PowerSource.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-PowerSource.ps1

# >>> COMPONENT modular/lib/components/Toolkit-BitLockerStatus.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-BitLockerStatus.ps1

# >>> COMPONENT modular/lib/components/Toolkit-Log.ps1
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
# <<< COMPONENT modular/lib/components/Toolkit-Log.ps1

# >>> COMPONENT modular/lib/components/Toolkit-DependencyCheck.ps1
# ============================================================================
# Component : Toolkit-DependencyCheck
# Version   : 1.3.0
# Requires  : Windows PowerShell 5.0 or later or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: none (runs first, before anything else can fail)
# Purpose   : Start-of-run dependency check that tells the user what to do.
#               Test-ToolkitDependencies - Windows build range (with the other edition
#                   to use when outside it), Server Core, Windows PowerShell / PowerShell
#                   version and edition, FullLanguage mode, 32-bit process on 64-bit
#                   Windows, Administrator, required and optional commands, built-in
#                   modules and System32 programs. Each item is Ok, Info, Warn or Block
#                   and carries an Action line in plain words.
#               Get-ToolkitElevationState - admin awareness (1.1.0): elevated or not,
#                   SYSTEM, whether this user can elevate (member of Administrators with
#                   a filtered token) and what to do about it.
#               Get-ToolkitPowerShell7Status - is PowerShell 7 installed (MSI, Microsoft
#                   Store / MSIX, or on PATH; 1.2.0 finds all of them, in the same order
#                   as the launcher), is that version still supported, and can it be
#                   installed safely on this PC (and how). Result has Source.
#               Write-ToolkitDependencyReport - prints the result: blockers, warnings
#                   and advice (every Ok line too with -ShowAll).
#             -Admin None | Recommended | Required (1.1.0) says how much the tool needs
#             Administrator: Required blocks, Recommended warns and lists what is skipped
#             (-AdminOnlyChecks), None says nothing. The old -RequireAdmin $true still
#             works and means -Admin Required.
#             Read-only. Nothing is installed or changed.
# Source    : Written for all six tools in Powershell-sub-components- 1.6.0.
#             PowerShell facts from Microsoft Learn: "Install PowerShell 7 on Windows",
#             "PowerShell Support Lifecycle", "Differences between Windows PowerShell 5.1
#             and PowerShell 7.x" (read 2026-12-01).
# ============================================================================
Set-StrictMode -Version 2.0

# Supported PowerShell 7 releases and their end of support (PowerShell Support
# Lifecycle, read 2026-12-01). Update this table when Microsoft publishes a new release.
$script:ToolkitPs7Support = @(
    @{ Minor = '7.6'; EndOfSupport = [datetime]'2028-11-14'; Kind = 'LTS' },
    @{ Minor = '7.5'; EndOfSupport = [datetime]'2026-11-10'; Kind = 'Stable' },
    @{ Minor = '7.4'; EndOfSupport = [datetime]'2026-11-10'; Kind = 'LTS' }
)
$script:ToolkitPs7Recommended = '7.6 (LTS)'

function Get-ToolkitDepOsFacts {
    # Build, UBR, installation type and architecture from the 64-bit registry view and
    # the environment, without any other component.
    $f = [ordered]@{ Build = 0; InstallationType = ''; ProductName = ''; Is64BitOS = [Environment]::Is64BitOperatingSystem; Architecture = '' }
    try {
        $view = [Microsoft.Win32.RegistryView]::Default
        if ([Environment]::Is64BitOperatingSystem) { $view = [Microsoft.Win32.RegistryView]::Registry64 }
        $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, $view)
        $k = $base.OpenSubKey('SOFTWARE\Microsoft\Windows NT\CurrentVersion')
        if ($null -ne $k) {
            $b = 0
            if ([int]::TryParse([string]$k.GetValue('CurrentBuildNumber', ''), [ref]$b)) { $f.Build = $b }
            $f.InstallationType = [string]$k.GetValue('InstallationType', '')
            $f.ProductName = [string]$k.GetValue('ProductName', '')
            $k.Close()
        }
        $e = $base.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment')
        if ($null -ne $e) { $f.Architecture = [string]$e.GetValue('PROCESSOR_ARCHITECTURE', ''); $e.Close() }
        $base.Close()
    } catch {}
    if ($f.Build -eq 0) { try { $f.Build = [Environment]::OSVersion.Version.Build } catch {} }
    if ([string]::IsNullOrEmpty($f.Architecture)) { $f.Architecture = [string]$env:PROCESSOR_ARCHITECTURE }
    return [PSCustomObject]$f
}

function Get-ToolkitElevationState {
    $r = [ordered]@{ IsAdmin = $false; IsSystem = $false; CanElevate = $false; Identity = ''; Advice = '' }
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $r.Identity = $id.Name
        $r.IsSystem = ($id.User.Value -eq 'S-1-5-18')
        $r.IsAdmin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        if (-not $r.IsAdmin) {
            # A filtered (UAC) token still lists the Administrators group, marked deny-only.
            $r.CanElevate = (@($id.Groups | Where-Object { $_.Value -eq 'S-1-5-32-544' }).Count -gt 0)
        }
    } catch {}
    if ($r.IsAdmin) { $r.Advice = 'Running as Administrator.' }
    elseif ($r.CanElevate) { $r.Advice = 'Not elevated. Right-click the .cmd file and choose Run as administrator, or answer Y to the elevation prompt.' }
    else { $r.Advice = 'Not elevated, and this account is not an administrator. Sign in as an administrator, or ask one to run the tool.' }
    return [PSCustomObject]$r
}

function Test-ToolkitMicrosoftPublisher {
    # Is this binary published by Microsoft? Read-only. Two proofs, either is enough:
    #  1. A valid Authenticode signature whose signer is "CN=Microsoft Corporation".
    #  2. For a Microsoft Store / MSIX app (files under WindowsApps, where the alias file cannot be
    #     signature-checked): an installed package with the given name whose publisher is
    #     "CN=Microsoft Corporation" and whose publisher id is 8wekyb3d8bbwe (Microsoft's id).
    param([string]$Path, [string]$PackageName = '')
    $res = [ordered]@{ Verified = $false; Method = ''; Publisher = '' }
    if ([string]::IsNullOrEmpty($Path)) { return [PSCustomObject]$res }
    try {
        $sig = Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop
        if ($null -ne $sig -and [string]$sig.Status -eq 'Valid' -and $null -ne $sig.SignerCertificate) {
            $subj = [string]$sig.SignerCertificate.Subject
            if ($subj -match '^CN=Microsoft Corporation(,|$)') { $res.Verified = $true; $res.Method = 'Signature'; $res.Publisher = 'Microsoft Corporation' }
        }
    } catch {}
    if (-not $res.Verified -and -not [string]::IsNullOrEmpty($PackageName) -and $Path -like '*\WindowsApps\*') {
        try {
            $pk = @(Get-AppxPackage -Name $PackageName -ErrorAction Stop) | Where-Object { [string]$_.PublisherId -eq '8wekyb3d8bbwe' -and [string]$_.Publisher -match '^CN=Microsoft Corporation(,|$)' } | Select-Object -First 1
            if ($null -ne $pk) { $res.Verified = $true; $res.Method = 'Package'; $res.Publisher = 'Microsoft Corporation' }
        } catch {}
    }
    return [PSCustomObject]$res
}

function Get-ToolkitWindowsTerminalStatus {
    # Windows Terminal (stable) from the Microsoft Store: the wt.exe alias, the package folder, or an
    # install under Program Files / the user's Programs folder. Only used when published by Microsoft.
    # Terminal Preview and Canary are not used.
    $r = [ordered]@{ Installed = $false; Path = ''; Source = ''; Verified = $false; Advice = '' }
    $cands = New-Object System.Collections.Generic.List[object]
    $lad = [string]$env:LOCALAPPDATA
    $pf = [string]$env:ProgramW6432
    if ([string]::IsNullOrEmpty($pf)) { $pf = [string]$env:ProgramFiles }
    if (-not [string]::IsNullOrEmpty($lad)) { $cands.Add(@((Join-Path $lad 'Microsoft\WindowsApps\wt.exe'), 'Store')) }
    if (-not [string]::IsNullOrEmpty($pf)) {
        $cands.Add(@((Join-Path $pf 'Windows Terminal\wt.exe'), 'ProgramFiles'))
        try {
            foreach ($d in @(Get-ChildItem -LiteralPath (Join-Path $pf 'WindowsApps') -Directory -Filter 'Microsoft.WindowsTerminal_*__8wekyb3d8bbwe' -ErrorAction Stop | Sort-Object Name)) {
                $cands.Add(@((Join-Path $d.FullName 'wt.exe'), 'Store'))
            }
        } catch {}
    }
    if (-not [string]::IsNullOrEmpty($lad)) { $cands.Add(@((Join-Path $lad 'Programs\Windows Terminal\wt.exe'), 'UserProgram')) }
    foreach ($c in $cands) {
        if (-not (Test-Path -LiteralPath $c[0])) { continue }
        $v = Test-ToolkitMicrosoftPublisher -Path $c[0] -PackageName 'Microsoft.WindowsTerminal'
        if ($v.Verified) { $r.Installed = $true; $r.Path = $c[0]; $r.Source = $c[1]; $r.Verified = $true; break }
        if ($r.Advice -eq '') { $r.Advice = 'A wt.exe at ' + $c[0] + ' was ignored because it could not be verified as published by Microsoft.' }
    }
    if (-not $r.Installed -and $r.Advice -eq '') { $r.Advice = 'Windows Terminal (Microsoft Store) was not found; the tool runs in the console window instead.' }
    return [PSCustomObject]$r
}

function Get-ToolkitPowerShell7Status {
    param([datetime]$Now = (Get-Date))
    $os = Get-ToolkitDepOsFacts
    $pf = [string]$env:ProgramW6432
    if ([string]::IsNullOrEmpty($pf)) { $pf = [string]$env:ProgramFiles }
    $lad = [string]$env:LOCALAPPDATA
    $r = [ordered]@{
        Installed = $false; Path = ''; Source = ''; Version = ''; Supported = $null; EndOfSupport = $null
        Preview = $false; Verified = $false; Publisher = ''; Rejected = ''; StableFallback = 'Windows PowerShell 5.1'
        CanInstall = $false; InstallCommand = ''; Advice = ''; Status = 'Info'
    }
    # Candidates, stable first (same order as the launcher): MSI, pwsh on PATH, the Microsoft Store
    # execution alias, the Store package folder, the Store package list; then the preview builds
    # (preview MSI, preview alias, preview package). A Store / MSIX install lives under WindowsApps,
    # never under Program Files, so the MSI path alone misses it. Every candidate must be published
    # by Microsoft (Test-ToolkitMicrosoftPublisher) or it is ignored and listed in Rejected.
    $cands = New-Object System.Collections.Generic.List[object]
    if (-not [string]::IsNullOrEmpty($pf)) { $cands.Add(@((Join-Path $pf 'PowerShell\7\pwsh.exe'), 'MSI', 'Microsoft.PowerShell', '')) }
    try {
        foreach ($cm in @(Get-Command -Name 'pwsh' -CommandType Application -All -ErrorAction SilentlyContinue)) {
            if (-not [string]::IsNullOrEmpty([string]$cm.Source)) {
                $srcName = 'PATH'
                if ([string]$cm.Source -like '*\WindowsApps\*') { $srcName = 'Store' }
                $cands.Add(@([string]$cm.Source, $srcName, 'Microsoft.PowerShell', ''))
            }
        }
    } catch {}
    if (-not [string]::IsNullOrEmpty($lad)) { $cands.Add(@((Join-Path $lad 'Microsoft\WindowsApps\pwsh.exe'), 'Store', 'Microsoft.PowerShell', '')) }
    if (-not [string]::IsNullOrEmpty($pf)) {
        # Listing WindowsApps needs rights the user may not have; failure just means "not found here".
        try {
            foreach ($d in @(Get-ChildItem -LiteralPath (Join-Path $pf 'WindowsApps') -Directory -Filter 'Microsoft.PowerShell_*__8wekyb3d8bbwe' -ErrorAction Stop | Sort-Object Name)) {
                $cands.Add(@((Join-Path $d.FullName 'pwsh.exe'), 'Store', 'Microsoft.PowerShell', ''))
            }
        } catch {}
    }
    try {
        # Store package list (Get-AppxPackage can be unavailable in some sessions, which is fine).
        $pkg = @(Get-AppxPackage -Name 'Microsoft.PowerShell' -ErrorAction Stop) | Sort-Object { [version]$_.Version } | Select-Object -Last 1
        if ($null -ne $pkg -and -not [string]::IsNullOrEmpty([string]$pkg.InstallLocation)) {
            $cands.Add(@((Join-Path ([string]$pkg.InstallLocation) 'pwsh.exe'), 'Store', 'Microsoft.PowerShell', [string]$pkg.Version))
        }
    } catch {}
    if (-not [string]::IsNullOrEmpty($pf)) { $cands.Add(@((Join-Path $pf 'PowerShell\7-preview\pwsh.exe'), 'MSI', 'Microsoft.PowerShellPreview', '')) }
    if (-not [string]::IsNullOrEmpty($lad)) { $cands.Add(@((Join-Path $lad 'Microsoft\WindowsApps\pwsh-preview.exe'), 'Store', 'Microsoft.PowerShellPreview', '')) }
    try {
        $pkp = @(Get-AppxPackage -Name 'Microsoft.PowerShellPreview' -ErrorAction Stop) | Sort-Object { [version]$_.Version } | Select-Object -Last 1
        if ($null -ne $pkp -and -not [string]::IsNullOrEmpty([string]$pkp.InstallLocation)) {
            $cands.Add(@((Join-Path ([string]$pkp.InstallLocation) 'pwsh.exe'), 'Store', 'Microsoft.PowerShellPreview', [string]$pkp.Version))
        }
    } catch {}
    $stable = $null; $preview = $null; $rejected = New-Object System.Collections.Generic.List[string]
    foreach ($c in $cands) {
        if ($null -ne $stable) { break }
        $cp = [string]$c[0]
        if (-not (Test-Path -LiteralPath $cp)) { continue }
        $ver = [string]$c[3]
        if ($ver -eq '') { try { $ver = [string](Get-Item -LiteralPath $cp -ErrorAction Stop).VersionInfo.ProductVersion } catch {} }
        $isPre = ($cp -match '\\7-preview\\|pwsh-preview\.exe|PowerShellPreview') -or ($ver -match '-(preview|rc)') -or ([string]$c[2] -like '*Preview')
        $pk = [string]$c[2]
        if ($isPre) { $pk = 'Microsoft.PowerShellPreview' }
        $v = Test-ToolkitMicrosoftPublisher -Path $cp -PackageName $pk
        if (-not $v.Verified) { $rejected.Add($cp); continue }
        $hit = [PSCustomObject]@{ Path = $cp; Source = [string]$c[1]; Version = $ver; Publisher = $v.Publisher; Preview = $isPre }
        if ($isPre) { if ($null -eq $preview) { $preview = $hit } } else { $stable = $hit }
    }
    $pick = $stable
    if ($null -eq $pick) { $pick = $preview }
    $r.Rejected = ($rejected.ToArray() -join '; ')
    if ($null -ne $pick) {
        $r.Installed = $true; $r.Verified = $true
        $r.Path = $pick.Path; $r.Source = $pick.Source; $r.Version = $pick.Version; $r.Publisher = $pick.Publisher; $r.Preview = $pick.Preview
        if ([string]::IsNullOrEmpty($r.Version)) {
            # The Store alias is a reparse point that does not report a file version; ask the package.
            try {
                $pn = 'Microsoft.PowerShell'
                if ($r.Preview) { $pn = 'Microsoft.PowerShellPreview' }
                $pk2 = @(Get-AppxPackage -Name $pn -ErrorAction Stop) | Sort-Object { [version]$_.Version } | Select-Object -Last 1
                if ($null -ne $pk2) { $r.Version = [string]$pk2.Version }
            } catch {}
        }
        $mm = [regex]::Match([string]$r.Version, '^(\d+\.\d+)')
        if (-not $r.Preview) {
            $row = $null
            if ($mm.Success) { $row = @($script:ToolkitPs7Support | Where-Object { $_.Minor -eq $mm.Groups[1].Value }) | Select-Object -First 1 }
            if ($null -ne $row) {
                $r.EndOfSupport = $row.EndOfSupport
                $r.Supported = ($Now -le $row.EndOfSupport)
            } elseif ($mm.Success) {
                $r.Supported = ([version]($mm.Groups[1].Value + '.0') -gt [version]'7.6.0')
            }
        }
    }
    $arch = ([string]$os.Architecture).ToUpperInvariant()
    $isServer = ([string]$os.InstallationType -like 'Server*')
    $isCore = ([string]$os.InstallationType -eq 'Server Core')
    if (-not $os.Is64BitOS -or $arch -eq 'X86') {
        $r.CanInstall = $false
        $r.Advice = 'This is 32-bit Windows. Microsoft publishes PowerShell 7 only for x64 and Arm64, so keep using Windows PowerShell 5.1 (the tool supports it).'
    } else {
        $r.CanInstall = $true
        # Since 7.6.0 winget installs the MSIX (Store) package by default. The launcher and this check
        # both find the MSI and the Store package, so the default winget command is enough; do not
        # add --installer-type wix on a PC that already has the Store copy (that would add a second one).
        if ($isServer -and [int]$os.Build -lt 26100) {
            $r.InstallCommand = 'Download the PowerShell 7.6 MSI (x64 or Arm64) from https://github.com/PowerShell/PowerShell/releases and run it as Administrator (winget is not available on Windows Server 2022 or earlier).'
        } elseif ($isCore) {
            $r.InstallCommand = 'Use the PowerShell 7.6 MSI or ZIP package from https://github.com/PowerShell/PowerShell/releases (winget is only included with Desktop Experience).'
        } else {
            $r.InstallCommand = 'winget install --id Microsoft.PowerShell --source winget'
        }
        if ($r.Installed -and $r.Preview) {
            $r.Status = 'Warn'
            $r.Advice = 'Only PowerShell 7 PREVIEW (' + $r.Version + ', ' + $r.Source + ') is installed. Preview builds are pre-release and not supported for production use. The launcher asks before using it (or use /AllowPreview) and otherwise falls back to Windows PowerShell 5.1. Install the stable release to avoid the question: ' + $r.InstallCommand
        } elseif ($r.Installed -and $r.Supported -eq $false) {
            $r.Status = 'Warn'
            $upd = $r.InstallCommand
            if ($r.Source -eq 'Store') { $upd = 'update it in the Microsoft Store (Downloads and updates), or: winget upgrade --id Microsoft.PowerShell' }
            elseif ($r.InstallCommand -like 'winget*') { $upd = 'winget upgrade --id Microsoft.PowerShell' }
            $r.Advice = 'PowerShell ' + $r.Version + ' is out of support. Update it to ' + $script:ToolkitPs7Recommended + ', or run the tool with /ForcePS5. Update: ' + $upd
        } elseif ($r.Installed) {
            $r.Advice = 'PowerShell ' + $r.Version + ' is installed (' + $r.Source + ') and supported.'
        } else {
            $rj = ''
            if ($r.Rejected -ne '') { $rj = ' A pwsh.exe at ' + $r.Rejected + ' was ignored because it could not be verified as published by Microsoft.' }
            $r.Advice = 'PowerShell 7 is not installed.' + $rj + ' It is optional: this tool runs on Windows PowerShell 5.1. It is safe to add because it installs side by side and does not replace Windows PowerShell 5.1. To install: ' + $r.InstallCommand
        }
    }
    return [PSCustomObject]$r
}

function Test-ToolkitDependencies {
    param(
        [string]$ToolName = 'This tool',
        [int]$MinimumBuild = 10240,
        [int]$MaximumBuild = 0,
        [string]$OutsideBuildAction = '',
        [version]$MinimumPSVersion = '5.1',
        [bool]$AllowServerCore = $true,
        [bool]$RequireAdmin = $false,
        [ValidateSet('None', 'Recommended', 'Required')]
        [string]$Admin = 'None',
        [string[]]$AdminOnlyChecks = @(),
        [bool]$Require64BitProcess = $false,
        [string[]]$Commands = @(),
        [string[]]$OptionalCommands = @(),
        [string[]]$Modules = @(),
        [string[]]$Programs = @(),
        [bool]$IncludePowerShell7Advice = $true
    )
    $items = New-Object System.Collections.Generic.List[object]
    $add = {
        param($Name, $Status, $Detail, $Action)
        $items.Add([PSCustomObject]@{ Name = $Name; Status = $Status; Detail = $Detail; Action = $Action })
    }
    $os = Get-ToolkitDepOsFacts

    # Windows build range: the other edition of the tool covers the rest.
    $b = [int]$os.Build
    $outside = ($b -gt 0 -and ($b -lt $MinimumBuild -or ($MaximumBuild -gt 0 -and $b -gt $MaximumBuild)))
    $range = 'build ' + $MinimumBuild + $(if ($MaximumBuild -gt 0) { ' to ' + $MaximumBuild } else { ' or later' })
    if ($outside) {
        $act = $OutsideBuildAction
        if ([string]::IsNullOrEmpty($act)) { $act = 'Use a Windows version this tool supports (' + $range + ').' }
        & $add 'Windows build' 'Block' ('Build ' + $b + ' is outside ' + $range + '.') $act
    } else {
        & $add 'Windows build' 'Ok' ('Build ' + $b + ' (' + $range + ')') ''
    }

    if ([string]$os.InstallationType -eq 'Server Core') {
        if ($AllowServerCore) { & $add 'Server Core' 'Info' 'Server Core: no desktop programs (Event Viewer, Notepad) to open reports.' 'Copy the report folder to a PC with a desktop to read it.' }
        else { & $add 'Server Core' 'Block' 'This tool needs Windows with a desktop.' 'Run it on Windows Server with Desktop Experience or on Windows 10/11.' }
    }

    # PowerShell version and edition.
    $psv = $PSVersionTable.PSVersion
    $ed = 'Desktop'
    try { $ed = [string]$PSVersionTable.PSEdition } catch {}
    $psName = $(if ($ed -eq 'Core') { 'PowerShell ' } else { 'Windows PowerShell ' }) + $psv.ToString()
    if ($psv -lt $MinimumPSVersion) {
        & $add 'PowerShell version' 'Block' ($psName + ' is older than ' + $MinimumPSVersion + '.') 'Windows PowerShell 5.1 is part of Windows 10 version 1607 (Anniversary Update) and Windows Server 2016 and later. Update Windows to get it.'
    } else {
        & $add 'PowerShell version' 'Ok' $psName ''
    }

    # FullLanguage mode (the launcher checks this too; a direct .ps1 run does not).
    $lm = 'FullLanguage'
    try { $lm = [string]$ExecutionContext.SessionState.LanguageMode } catch {}
    if ($lm -ne 'FullLanguage') {
        & $add 'Language mode' 'Block' ('PowerShell runs in ' + $lm + ' mode (AppLocker or App Control for Business policy).') 'Ask the administrator of this PC to allow the tool, or run it where FullLanguage mode is allowed.'
    }

    # 32-bit PowerShell on 64-bit Windows sees a redirected registry and System32.
    if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
        $st = $(if ($Require64BitProcess) { 'Block' } else { 'Warn' })
        & $add '64-bit PowerShell' $st 'This is 32-bit PowerShell on 64-bit Windows; some modules (BitLocker, Storage, Appx) and System32 programs are not visible.' 'Start the tool from its .cmd file, which opens 64-bit PowerShell, or run %SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe.'
    }

    if ($RequireAdmin) { $Admin = 'Required' }
    $elev = Get-ToolkitElevationState
    if ($Admin -ne 'None' -and -not $elev.IsAdmin) {
        if ($Admin -eq 'Required') {
            & $add 'Administrator' 'Block' 'The session is not elevated.' $elev.Advice
        } else {
            $skipped = ''
            if (@($AdminOnlyChecks).Count -gt 0) { $skipped = ' Skipped without it: ' + (@($AdminOnlyChecks) -join ', ') + '.' }
            & $add 'Administrator' 'Warn' ('Not elevated, so the results are partial.' + $skipped) $elev.Advice
        }
    }

    foreach ($c in @($Commands)) {
        if ([string]::IsNullOrEmpty($c)) { continue }
        if ($null -eq (Get-Command -Name $c -ErrorAction SilentlyContinue)) {
            & $add ('Command ' + $c) 'Block' ($c + ' is not available in ' + $psName + '.') $(if ($ed -eq 'Core') { 'Run the tool with /ForcePS5 to use Windows PowerShell 5.1.' } else { 'This Windows installation is missing a built-in part; run the System Repair Toolkit or DISM /RestoreHealth.' })
        }
    }
    foreach ($c in @($OptionalCommands)) {
        if ([string]::IsNullOrEmpty($c)) { continue }
        if ($null -eq (Get-Command -Name $c -ErrorAction SilentlyContinue)) {
            & $add ('Command ' + $c) 'Warn' ($c + ' is not available; the checks that use it are skipped.') 'Nothing to do unless you need those checks; the Windows feature that provides it may not be installed on this edition.'
        }
    }
    foreach ($m in @($Modules)) {
        if ([string]::IsNullOrEmpty($m)) { continue }
        if ($null -eq (Get-Module -ListAvailable -Name $m -ErrorAction SilentlyContinue)) {
            & $add ('Module ' + $m) 'Warn' ('The built-in ' + $m + ' module is not available.') 'The checks that need it are skipped. It ships with Windows features that may not be installed on this edition.'
        }
    }
    $sysDir = [string][Environment]::SystemDirectory
    foreach ($p in @($Programs)) {
        if ([string]::IsNullOrEmpty($p) -or [string]::IsNullOrEmpty($sysDir)) { continue }
        $full = Join-Path $sysDir $p
        if (-not (Test-Path -LiteralPath $full)) {
            & $add ('Program ' + $p) 'Block' ($p + ' was not found in ' + [Environment]::SystemDirectory + '.') 'This Windows installation is missing a built-in program; run the System Repair Toolkit or DISM /RestoreHealth.'
        }
    }

    $ps7 = $null
    if ($IncludePowerShell7Advice) {
        $ps7 = Get-ToolkitPowerShell7Status
        if ($ps7.Status -eq 'Warn') { & $add 'PowerShell 7' 'Warn' $ps7.Advice '' }
        else { & $add 'PowerShell 7' 'Info' $ps7.Advice '' }
    }

    $blocked = @($items | Where-Object { $_.Status -eq 'Block' }).Count
    $warned = @($items | Where-Object { $_.Status -eq 'Warn' }).Count
    return [PSCustomObject]@{
        ToolName = $ToolName; Ok = ($blocked -eq 0); Blocked = $blocked; Warnings = $warned
        Items = $items.ToArray(); Os = $os; PowerShell7 = $ps7; Elevation = $elev
    }
}

function Write-ToolkitDependencyReport {
    param(
        [Parameter(Mandatory = $true)]$Result,
        [switch]$ShowAll
    )
    $title = '[DEPENDENCIES] ' + $Result.ToolName + ': '
    if ($Result.Blocked -gt 0) { Write-Host ($title + $Result.Blocked + ' blocker(s), ' + $Result.Warnings + ' warning(s)') -ForegroundColor Red }
    elseif ($Result.Warnings -gt 0) { Write-Host ($title + 'ready, ' + $Result.Warnings + ' warning(s)') -ForegroundColor Yellow }
    else { Write-Host ($title + 'ready') -ForegroundColor Green }
    foreach ($i in @($Result.Items)) {
        # Ok lines only with -ShowAll; Info lines (PowerShell 7 advice, Server Core) always.
        if (-not $ShowAll -and $i.Status -eq 'Ok') { continue }
        $color = 'Gray'
        $tag = '[OK]   '
        switch ($i.Status) {
            'Block' { $color = 'Red'; $tag = '[BLOCK]' }
            'Warn'  { $color = 'Yellow'; $tag = '[WARN] ' }
            'Info'  { $color = 'Cyan'; $tag = '[INFO] ' }
        }
        Write-Host ('  ' + $tag + ' ' + $i.Name + ': ' + $i.Detail) -ForegroundColor $color
        if (-not [string]::IsNullOrEmpty([string]$i.Action)) { Write-Host ('          Action: ' + $i.Action) -ForegroundColor $color }
    }
}
# <<< COMPONENT modular/lib/components/Toolkit-DependencyCheck.ps1

# ============================================================================
# Repair functions (kept identical in windows11_repair.cmd, windows_repair_compat.cmd
# and modular\lib, modular\steps; scripts/verify_toolkit.mjs checks this)
# ============================================================================
# >>> MODULE modular/lib/logging.cmd
function Write-RtLog {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Message)
    Write-Host $Message
    Write-RtLogOnly $Message
}

function Write-RtLogOnly {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Message)
    # Debug log only (shared Toolkit-Log): nothing is shown in the terminal.
    if (-not $script:SessionLog) { return }
    Write-ToolkitDebugOnly $Message
}

function Test-RtIsReparsePoint {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        return (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)
    } catch { return $true }
}

function Initialize-RtSessionLog {
    # Logs go to <script folder>\logs only (shared Toolkit-Log): a very detailed debug log
    # plus a transcript, never shown in the terminal. No log is written when the script
    # folder is writable by standard users or the logs folder is a reparse point, because
    # an elevated run must not write into a folder a standard user can redirect.
    if ($env:TOOLKIT_NO_LOG -eq '1') {
        $script:SessionLog = $null
        Write-Host '[INFO] Session log file disabled (/NoLog).'
        return
    }
    if ($script:UnsafeDir -or (Test-RtIsReparsePoint (Join-Path $ScriptDir 'logs'))) {
        $script:SessionLog = $null
        Write-Host '[WARN] No log file is written: the script folder is not an administrator-only folder.'
        return
    }
    $path = ''
    try { $path = [string](Initialize-ToolkitLog -PreferredDir $ScriptDir -Prefix 'SystemRepair') } catch { $path = '' }
    if ($path) {
        $script:SessionLog = $path
        $env:LOG_FILE = $path
        Write-ToolkitDebugOnly ("Tool: $($env:TOOL_NAME) v$($env:TOOL_VERSION); script dir: $ScriptDir; unsafe dir: $($script:UnsafeDir)")
        Write-Host "[INFO] Session log: $($script:SessionLog)"
    } else {
        $script:SessionLog = $null
        Write-Host '[WARN] Could not create a session log file; continuing without one.'
    }
}
# <<< MODULE modular/lib/logging.cmd

# >>> MODULE modular/lib/progress_ui.cmd
function Start-RtStage {
    param(
        [Parameter(Mandatory)][int]$Index,
        [Parameter(Mandatory)][string]$Name
    )
    $script:StageIndex    = $Index
    $script:StageName     = $Name
    $script:StageStartUtc = [DateTime]::UtcNow
    Set-ToolkitActivityStep -Step $Index -Label $Name
    Write-RtLogOnly ('==== Step {0} of {1}: {2} (run time so far {3}) ====' -f $Index, $script:StageTotal, $Name, (Format-ToolkitDuration -Duration ([DateTime]::UtcNow - $script:RunStartUtc)))
}

function Complete-RtStage {
    param([Parameter(Mandatory)][string]$Result)
    if ($script:StageIndex -le 0) { return }
    $took = Format-ToolkitDuration -Duration ([DateTime]::UtcNow - $script:StageStartUtc)
    $script:StepResults.Add([PSCustomObject]@{
        Step     = "$($script:StageIndex)/$($script:StageTotal) $($script:StageName)"
        Result   = $Result
        Duration = $took
    })
    Write-RtLog "  [Step done] $Result ($took)"
}

function Write-RtSummary {
    if ($script:StepResults.Count -eq 0 -or $script:SummaryWritten) { return }
    $script:SummaryWritten = $true
    Write-RtLog ''
    Write-RtLog '============================================================================'
    Write-RtLog ('  RUN SUMMARY  (total time {0})' -f (Format-ToolkitDuration -Duration ([DateTime]::UtcNow - $script:RunStartUtc)))
    Write-RtLog '============================================================================'
    foreach ($r in $script:StepResults) {
        Write-RtLog ('  {0,-44} {1,9}  {2}' -f $r.Step, $r.Duration, $r.Result)
    }
    if ($script:RestartRequired) {
        Write-RtLog '  [!] Windows reported that a restart is needed to finish servicing.'
    }
    if ($script:SessionLog) { Write-RtLog "  Session log: $($script:SessionLog)" }
    Write-RtLog '============================================================================'
}

function Invoke-RtNativeTool {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Arguments,
        [Parameter(Mandatory)][string]$Activity
    )
    $exeName = [IO.Path]::GetFileName($FilePath)
    Write-RtLog "  [Running] $exeName $Arguments"
    $logPath = if ($script:SessionLog) { $script:SessionLog } else { '' }
    $run = Invoke-ToolkitProcessWithActivity -FilePath $FilePath -ArgumentList $Arguments -Label $Activity -LogPath $logPath
    Write-RtLog ('  [Result] {0} exited with code {1} after {2}.' -f $exeName, $run.ExitCode, $run.DurationText)
    return [PSCustomObject]@{
        ExitCode = [int]$run.ExitCode
        Lines    = @(@($run.Output) + @($run.ErrorOutput))
    }
}
# <<< MODULE modular/lib/progress_ui.cmd

# >>> MODULE modular/lib/timed_prompts.cmd
function Clear-RtConsoleKeyBuffer {
    try {
        while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
    } catch {}
}

function Read-RtTimedYesNo {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [Parameter(Mandatory)][string]$Label,
        [int]$TimeoutSeconds = 90,
        [ValidateSet('Y','N')][string]$Default = 'N'
    )
    Write-RtLogOnly "  [Prompt] $Label (${TimeoutSeconds}s, default $Default)"
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') {
        Write-RtLog "  [Choice] $Label result: $Default (/NonInteractive)"
        return $Default
    }

    Clear-ToolkitActivityStatus
    Set-ToolkitActivityWaiting -Waiting $true
    Clear-RtConsoleKeyBuffer
    Write-Host "$Prompt [Y/N] (defaults to $Default in ${TimeoutSeconds}s, Esc cancels): " -NoNewline
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $result   = $null
    try {
        while ((Get-Date) -lt $deadline) {
            if ([Console]::KeyAvailable) {
                $key = [Console]::ReadKey($true)
                if ($key.Key -eq 'Y')      { Write-Host 'Y';      $result = 'Y';      break }
                if ($key.Key -eq 'N')      { Write-Host 'N';      $result = 'N';      break }
                if ($key.Key -eq 'Escape') { Write-Host 'CANCEL'; $result = 'CANCEL'; break }
            }
            Start-Sleep -Milliseconds 100
        }
        if (-not $result) {
            Write-Host "$Default (timeout)"
            $result = $Default
        }
    } catch {
        Write-Host "$Default (no console input available)"
        $result = $Default
    } finally {
        Set-ToolkitActivityWaiting -Waiting $false
    }
    Write-RtLogOnly "  [Choice] $Label result: $result"
    return $result
}

function Read-RtTimedIndex {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [Parameter(Mandatory)][string]$Label,
        [Parameter(Mandatory)][int[]]$ValidIndices,
        [Parameter(Mandatory)][int]$DefaultIndex,
        [int]$TimeoutSeconds = 90
    )
    $validList = ($ValidIndices -join ', ')
    Write-RtLogOnly "  [Prompt] $Label (valid: $validList; ${TimeoutSeconds}s, default $DefaultIndex)"
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') {
        Write-RtLog "  [Choice] $Label result: $DefaultIndex (/NonInteractive)"
        return $DefaultIndex
    }

    Clear-ToolkitActivityStatus
    Set-ToolkitActivityWaiting -Waiting $true
    Clear-RtConsoleKeyBuffer
    Write-Host "$Prompt [$validList] (defaults to $DefaultIndex in ${TimeoutSeconds}s, Esc cancels): " -NoNewline
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $buf      = ''
    $result   = $null
    try {
        while ((Get-Date) -lt $deadline) {
            if (-not [Console]::KeyAvailable) {
                Start-Sleep -Milliseconds 100
                continue
            }
            $key = [Console]::ReadKey($true)
            if ($key.Key -eq 'Escape') {
                Write-Host ' CANCEL'
                $result = -1
                break
            }
            if ($key.Key -eq 'Enter') {
                if ([string]::IsNullOrWhiteSpace($buf)) {
                    Write-Host "$DefaultIndex"
                    $result = $DefaultIndex
                } else {
                    Write-Host ''
                    $parsed = 0
                    $result = if ([int]::TryParse($buf, [ref]$parsed)) { $parsed } else { 0 }
                }
                break
            }
            if ($key.Key -eq 'Backspace') {
                if ($buf.Length -gt 0) {
                    $buf = $buf.Substring(0, $buf.Length - 1)
                    Write-Host "`b `b" -NoNewline
                }
                continue
            }
            if ($key.KeyChar -match '^[0-9]$' -and $buf.Length -lt 4) {
                $buf += $key.KeyChar
                Write-Host $key.KeyChar -NoNewline
            }
        }
        if ($null -eq $result) {
            Write-Host "$DefaultIndex (timeout)"
            $result = $DefaultIndex
        }
    } catch {
        Write-Host "$DefaultIndex (no console input available)"
        $result = $DefaultIndex
    } finally {
        Set-ToolkitActivityWaiting -Waiting $false
    }
    Write-RtLogOnly "  [Choice] $Label result: $result"
    return $result
}

function Wait-RtSkippableSeconds {
    param(
        [int]$Seconds = 10,
        [Parameter(Mandatory)][string]$NextStepLabel
    )
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { return }
    Clear-RtConsoleKeyBuffer
    $deadline = (Get-Date).AddSeconds($Seconds)
    try {
        while ((Get-Date) -lt $deadline) {
            if ([Console]::KeyAvailable) {
                [void][Console]::ReadKey($true)
                break
            }
            $rem = [int][Math]::Ceiling(($deadline - (Get-Date)).TotalSeconds)
            Write-ToolkitActivityStatus -Text "$NextStepLabel starts in ${rem}s (press any key to start now)"
            Start-Sleep -Milliseconds 200
        }
    } catch {
        Start-Sleep -Seconds $Seconds
    }
    Clear-ToolkitActivityStatus
}

function Confirm-RtRiskyStep {
    param(
        [Parameter(Mandatory)][string]$Word,
        [Parameter(Mandatory)][string]$Prompt,
        [string[]]$Details = @()
    )
    Clear-ToolkitActivityStatus
    $ok = Read-ToolkitTypedConfirmation -Word $Word -Prompt $Prompt -Details $Details -TimeoutSeconds 300 -NonInteractive ($env:TOOLKIT_NONINTERACTIVE -eq '1')
    $txt = if ($ok) { 'confirmed' } else { 'not confirmed' }
    Write-RtLogOnly "  [Confirm $Word] $Prompt -> $txt"
    return [bool]$ok
}
# <<< MODULE modular/lib/timed_prompts.cmd

# >>> MODULE modular/lib/notice_dialog.cmd
function Show-RtNotice {
    param(
        [Parameter(Mandatory)][string[]]$Lines,
        [int]$ExitCode = 1
    )
    Clear-ToolkitActivityStatus
    $noticePrimary  = Join-Path $ScriptDir 'dism_repair_notice.log'
    $noticeFallback = Join-Path "$env:SystemRoot\Logs" 'dism_repair_notice.log'
    $noticePath     = $noticePrimary
    if ($script:UnsafeDir -or (Test-RtIsReparsePoint $noticePath)) { $noticePath = $noticeFallback }

    $rule = '============================================================================'
    $body = @($rule, "  SYSTEM REPAIR NOTICE  [$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')]  exit code $ExitCode", $rule, '') + $Lines + @('', $rule)
    try {
        Set-Content -LiteralPath $noticePath -Value $body -Encoding UTF8 -ErrorAction Stop
    } catch {
        $noticePath = $noticeFallback
        try { Set-Content -LiteralPath $noticePath -Value $body -Encoding UTF8 -ErrorAction Stop } catch { $noticePath = '(could not be written)' }
    }
    Write-RtLogOnly '--- NOTICE / STOP ---'
    foreach ($l in $Lines) { Write-RtLogOnly $l }
    Write-RtLogOnly "Notice log: $noticePath"

    $color = if ($ExitCode -eq 2 -or $ExitCode -eq 4) { 'Yellow' } else { 'Red' }
    Write-Host ''
    foreach ($l in $body) { Write-Host $l -ForegroundColor $color }
    Write-Host "Notice log : $noticePath"
    $sLogDisp = if ($script:SessionLog) { $script:SessionLog } else { '(not started)' }
    Write-Host "Session log: $sLogDisp"
    Write-RtSummary
    $script:RunResult = if ($ExitCode -eq 2) { 'Cancelled' } elseif ($ExitCode -eq 0) { 'Completed' } else { 'Failed' }
    $global:TOOLKIT_EXIT_CODE = $ExitCode
    if ($script:RtHosted) {
        # Run from another script through Invoke-RtChecks: report the code instead of ending the process.
        $script:RtStopCode = $ExitCode
        throw 'RtStop'
    }
    exit $ExitCode
}
# <<< MODULE modular/lib/notice_dialog.cmd

# >>> MODULE modular/lib/dism_errors.cmd
function Invoke-RtDismFailure {
    param([Parameter(Mandatory)][int]$Code)
    $hex = '0x{0:x8}' -f $Code
    Write-RtLog "[ERROR] DISM failed with exit code $Code ($hex). The last 20 lines of dism.log are copied to the session log."
    $dismLog = "$env:SystemRoot\Logs\DISM\dism.log"
    if (Test-Path -LiteralPath $dismLog) {
        Get-Content -LiteralPath $dismLog -Tail 20 -ErrorAction SilentlyContinue | ForEach-Object { Write-RtLogOnly "  [dism.log] $_" }
    }
    $osLabel = if ($script:OsFamily) { $script:OsFamily } else { 'Windows' }
    $recStep = if ($script:OsBuildInt -ge 22621) {
        'If it keeps failing, use Settings > System > Recovery > Fix problems using Windows Update, or an in-place repair upgrade.'
    } else {
        "If it keeps failing, run an in-place repair upgrade from matching $osLabel ISO media (keeps files and apps)."
    }
    $media = "Attach $osLabel USB/ISO media of the same edition and build, run again, and choose it as the repair source."
    $map = @{
        '0x800f081f' = @('0x800F081F CBS_E_SOURCE_MISSING', 'DISM could not find the source files it needs (Windows Update blocked, WSUS, or media of a different build).', $media, 'Check the Group Policy "Specify settings for optional component installation and component repair".')
        '0x800f0906' = @('0x800F0906 CBS_E_DOWNLOAD_FAILURE', 'Repair files could not be downloaded from Windows Update (offline, proxy or firewall).', 'Check internet, proxy and firewall access.', $media)
        '0x800f0907' = @('0x800F0907', 'Group Policy stopped DISM from downloading repair files from Windows Update.', $media, 'Review HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU (UseWUServer) and the component repair policy.')
        '0x800f0954' = @('0x800F0954', 'The PC is managed by WSUS, which does not hold the repair files DISM asked for.', $media, 'Or enable the Group Policy "Specify settings for optional component installation and component repair" with "Download repair content and optional features directly from Windows Update" (RepairContentServerSource=2).')
        '0x800f0915' = @('0x800F0915', 'DISM could not find repair content that matches this build.', $media, $recStep)
        '0x800f0922' = @('0x800F0922 CBS_E_INSTALLERS_FAILED', 'A servicing installer failed (often low space on the EFI System Partition, or VPN / antivirus interference).', 'Check free space on the EFI System Partition and pause third-party antivirus or VPN software.', "Look in $env:SystemRoot\Logs\CBS\CBS.log for the installer that failed.")
        '0x800f0831' = @('0x800F0831 CBS_E_STORE_CORRUPTION', 'The component store is missing a manifest or a prerequisite update package.', 'Search CBS.log for 0x800f0831 to find the missing KB.', 'Install that KB from the Microsoft Update Catalog, or run an in-place repair upgrade.')
        '0x80073701' = @('0x80073701 ERROR_SXS_ASSEMBLY_MISSING', 'A component the store refers to could not be found.', 'Search CBS.log for ERROR_SXS_ASSEMBLY_MISSING to find the component.', $media)
        '0x00003701' = @('0x80073701 ERROR_SXS_ASSEMBLY_MISSING', 'A component the store refers to could not be found.', 'Search CBS.log for ERROR_SXS_ASSEMBLY_MISSING to find the component.', $media)
        '0x80073712' = @('0x80073712 ERROR_SXS_COMPONENT_STORE_CORRUPT', 'The component store is in an inconsistent state.', $media, $recStep)
        '0x00003712' = @('0x80073712 ERROR_SXS_COMPONENT_STORE_CORRUPT', 'The component store is in an inconsistent state.', $media, $recStep)
        '0x800706be' = @('0x800706BE RPC_S_CALL_FAILED', 'The call to the TrustedInstaller service failed (service crash, or antivirus / EDR interference).', 'Check Event Viewer for TrustedInstaller errors and test with antivirus paused.', 'Restart the PC and run the repair again.')
        '0x000006be' = @('0x800706BE RPC_S_CALL_FAILED', 'The call to the TrustedInstaller service failed (service crash, or antivirus / EDR interference).', 'Check Event Viewer for TrustedInstaller errors and test with antivirus paused.', 'Restart the PC and run the repair again.')
        '0x80070070' = @('0x80070070 ERROR_DISK_FULL', "Not enough free space on $env:SystemDrive to stage repair files.", "Free 5 to 10 GB on $env:SystemDrive.", 'Run the repair again.')
        '0x00000070' = @('0x80070070 ERROR_DISK_FULL', "Not enough free space on $env:SystemDrive to stage repair files.", "Free 5 to 10 GB on $env:SystemDrive.", 'Run the repair again.')
        '0x00000570' = @('0x570 ERROR_FILE_CORRUPT', 'A file or folder on the disk is corrupt and unreadable.', "Run chkdsk $env:SystemDrive /f and restart to repair the file system first.", 'When chkdsk finishes cleanly, run the repair again.')
        '0x00000032' = @('0x32 ERROR_NOT_SUPPORTED', 'DISM /Online is not supported here (Windows PE, or the MiniNT registry key is present).', "Boot into normal $osLabel, or use DISM /Image: from Windows PE.", 'Check HKLM\SYSTEM\CurrentControlSet\Control\MiniNT.')
        '0x00000057' = @('0x57 ERROR_INVALID_PARAMETER', 'A DISM option or the /Source path was not valid.', 'Check the media path and image index (dism /Get-WimInfo) and dism.log.', 'Make sure the 64-bit System32\dism.exe is used.')
        '0x80070005' = @('0x80070005 E_ACCESSDENIED', 'Access was denied to system files, the component store or the repair media.', 'Confirm the script runs as Administrator and the media is readable; check antivirus tamper protection.', "Look in $env:SystemRoot\Logs\DISM\dism.log for the blocked path.")
        '0x00000005' = @('0x80070005 E_ACCESSDENIED', 'Access was denied to system files, the component store or the repair media.', 'Confirm the script runs as Administrator and the media is readable; check antivirus tamper protection.', "Look in $env:SystemRoot\Logs\DISM\dism.log for the blocked path.")
        '0x80070020' = @('0x80070020 ERROR_SHARING_VIOLATION', 'A file DISM needed was in use by another process (often antivirus or backup software scanning the component store).', 'Pause third-party antivirus or backup software, or restart the PC.', 'Run the repair again.')
        '0x00000020' = @('0x80070020 ERROR_SHARING_VIOLATION', 'A file DISM needed was in use by another process (often antivirus or backup software scanning the component store).', 'Pause third-party antivirus or backup software, or restart the PC.', 'Run the repair again.')
        '0x8007000e' = @('0x8007000E ERROR_OUTOFMEMORY', 'Not enough memory was available to finish the operation.', 'Close other programs, or restart the PC to free memory.', 'Run the repair again.')
        '0x0000000e' = @('0x8007000E ERROR_OUTOFMEMORY', 'Not enough memory was available to finish the operation.', 'Close other programs, or restart the PC to free memory.', 'Run the repair again.')
        '0xc000013a' = @('0xC000013A STATUS_CONTROL_C_EXIT', 'DISM was stopped by Ctrl+C before it finished.', 'Wait until dism.exe no longer shows in Task Manager.', 'Run the repair again and let DISM finish.')
    }
    $logs = "Logs: $env:SystemRoot\Logs\DISM\dism.log and $env:SystemRoot\Logs\CBS\CBS.log"
    if ($map.ContainsKey($hex)) {
        $info = $map[$hex]
        Show-RtNotice -ExitCode 3 -Lines @(
            "[ERROR] DISM failed: $($info[0]) (exit code $Code).",
            "Cause      : $($info[1])",
            "Next step 1: $($info[2])",
            "Next step 2: $($info[3])",
            $logs
        )
    }
    Show-RtNotice -ExitCode 3 -Lines @(
        "[ERROR] DISM failed with exit code $Code ($hex).",
        'Cause      : This code is not in the built-in list.',
        'Next step 1: Read the end of dism.log and CBS.log for the failing component.',
        "Next step 2: $recStep",
        $logs
    )
}
# <<< MODULE modular/lib/dism_errors.cmd

# >>> MODULE modular/lib/dism_compat.cmd
function Invoke-RtDismImageOp {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('CheckHealth','ScanHealth','RestoreHealth','StartComponentCleanup','AnalyzeComponentStore')]
        [string]$Operation,
        [string]$SourceArgs = ''
    )
    $dismArgs = "/English /Online /Cleanup-Image /$Operation"
    if ($SourceArgs) { $dismArgs += " $SourceArgs" }
    $run = Invoke-RtNativeTool -FilePath "$script:SysDir\dism.exe" -Arguments $dismArgs -Activity "DISM $Operation"
    $rc  = $run.ExitCode
    if ($rc -ne 0 -and $rc -ne 3010) { Invoke-RtDismFailure -Code $rc }
    if ($rc -eq 3010) { $script:RestartRequired = $true }

    $health = 'Healthy'
    if ($Operation -eq 'CheckHealth' -or $Operation -eq 'ScanHealth') {
        $joined = ($run.Lines -join "`n")
        if ($joined -match 'No component store corruption detected') {
            $health = 'Healthy'
        } elseif ($joined -match 'cannot be repaired|not repairable|non-repairable') {
            $health = 'NonRepairable'
        } elseif ($joined -match 'component store is repairable') {
            $health = 'Repairable'
        } else {
            $health = 'Unknown'
        }
    }
    return [PSCustomObject]@{
        ImageHealthState = $health
        RestartNeeded    = ($rc -eq 3010)
        ExitCode         = $rc
    }
}

function Get-RtWindowsImageCompat {
    param(
        [Parameter(Mandatory)][string]$ImagePath,
        [int]$Index = 0
    )
    $dismExe = "$script:SysDir\dism.exe"
    if ($Index -gt 0) {
        $out = @(& $dismExe /English /Get-WimInfo "/WimFile:$ImagePath" "/Index:$Index" 2>&1)
        if ($LASTEXITCODE -ne 0) { Invoke-RtDismFailure -Code $LASTEXITCODE }
        $name = ''; $ver = ''; $spb = 'N/A'
        foreach ($ln in $out) {
            $s = "$ln"
            if ($s -match '^\s*Name\s*:\s*(.+)$') { $name = $Matches[1].Trim() }
            elseif ($s -match '^\s*Version\s*:\s*(.+)$') { $ver = $Matches[1].Trim() }
            elseif ($s -match '^\s*ServicePack Build\s*:\s*(.+)$') { $spb = $Matches[1].Trim() }
        }
        return [PSCustomObject]@{ ImageIndex = $Index; ImageName = $name; Version = $ver; SPBuild = $spb }
    }
    $out = @(& $dismExe /English /Get-WimInfo "/WimFile:$ImagePath" 2>&1)
    if ($LASTEXITCODE -ne 0) { Invoke-RtDismFailure -Code $LASTEXITCODE }
    $list   = @()
    $curIdx = 0
    foreach ($ln in $out) {
        $s = "$ln"
        if ($s -match '^\s*Index\s*:\s*(\d+)\s*$') {
            $curIdx = [int]$Matches[1]
        } elseif ($s -match '^\s*Name\s*:\s*(.+)$' -and $curIdx -gt 0) {
            $list += [PSCustomObject]@{ ImageIndex = $curIdx; ImageName = $Matches[1].Trim() }
            $curIdx = 0
        }
    }
    return $list
}
# <<< MODULE modular/lib/dism_compat.cmd

# >>> MODULE modular/lib/temp_wim.cmd
function Remove-RtTempWim {
    if (-not $script:TempWim) { return }
    if (-not (Test-Path -LiteralPath $script:TempWim)) { $script:TempWim = $null; return }
    Remove-Item -LiteralPath $script:TempWim -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $script:TempWim) {
        Write-RtLog "[WARN] Could not remove the temporary image $($script:TempWim) (still in use?). Delete it by hand after DISM has finished."
    } else {
        Write-RtLog "[Cleanup] Removed the temporary image $($script:TempWim)"
    }
    $script:TempWim = $null
}
# <<< MODULE modular/lib/temp_wim.cmd

# >>> MODULE modular/lib/reboot_bitlocker.cmd
function Request-RtRestart {
    param([Parameter(Mandatory)][string]$Reason)
    $ok = Confirm-RtRiskyStep -Word 'RESTART' -Prompt "$Reason. Restart this PC in 2 minutes?" -Details @(
        'Open programs will be closed. Save your work first.',
        'You can cancel the countdown with: shutdown /a'
    )
    if (-not $ok) {
        Write-RtLog '  [SKIP] No restart scheduled.'
        return $false
    }

    $bl = Get-ToolkitBitLockerState -MountPoint $env:SystemDrive
    if ($bl.ProtectionOn -eq $true -and $bl.RequiresBootInput) {
        Write-RtLog "[WARN] BitLocker on $env:SystemDrive asks for a PIN, startup key or passphrase at boot ($($bl.KeyProtectors -join ', ')). Someone must unlock the PC at restart."
    } elseif ($bl.Found) {
        Write-RtLog "  [BitLocker] $env:SystemDrive protection $($bl.Protection); no pre-boot PIN or startup key (checked with $($bl.Source))."
    } else {
        Write-RtLog '  [BitLocker] BitLocker / Device Encryption is not available or the drive is not protected.'
    }

    Write-RtLog '[Running] shutdown.exe /r /t 120 /d p:2:2'
    & "$script:SysDir\shutdown.exe" /r /t 120 /d p:2:2 /c 'Windows repair script: restart to finish servicing. Save your work now.'
    $rc = $LASTEXITCODE
    if ($rc -eq 1190) {
        # ERROR_SHUTDOWN_IS_SCHEDULED: a restart or shutdown is already counting down.
        Write-RtLog '[WARN] A restart or shutdown is already scheduled on this PC (code 1190); no second one was added.'
        Write-RtLog '       Let it run, or cancel it with: shutdown /a'
        return $true
    }
    if ($rc -ne 0) {
        Write-RtLog "[ERROR] shutdown.exe failed with code $rc. Restart the PC yourself to finish."
        return $false
    }
    Write-RtLog 'Restart scheduled in 2 minutes. To cancel it, run: shutdown /a'
    return $true
}
# <<< MODULE modular/lib/reboot_bitlocker.cmd

# >>> MODULE modular/lib/wrap_target.cmd
function Invoke-RtWrapTarget {
    param(
        [Parameter(Mandatory)][string]$TargetPath,
        [string]$TargetArgs = ''
    )
    if (-not (Test-Path -LiteralPath $TargetPath)) {
        Write-Host "[ERROR] Target script not found: $TargetPath"
        return 1
    }
    if ($TargetPath.Equals($ScriptPath, [StringComparison]::OrdinalIgnoreCase)) {
        Write-Host '[ERROR] A script cannot wrap itself.'
        return 1
    }

    $wrapName = [IO.Path]::GetFileName($TargetPath)
    $wrapDir  = [IO.Path]::GetDirectoryName($TargetPath)
    if (-not $wrapDir) { $wrapDir = "$env:SystemRoot\System32" }
    $wrapExt  = [IO.Path]::GetExtension($TargetPath).ToLowerInvariant()
    $qeTag    = if ($script:Guards -and $script:Guards.QuickEditOff) { 'QuickEdit off' } else { 'QuickEdit unchanged' }

    try { $Host.UI.RawUI.WindowTitle = "[RUNNING | $qeTag] $wrapName" } catch {}
    Write-Host "[Wrapper] $qeTag and sleep blocked for this session. Running: $TargetPath"

    $startParams = @{
        WorkingDirectory = $wrapDir
        NoNewWindow      = $true
        Wait             = $true
        PassThru         = $true
    }
    if ($wrapExt -eq '.ps1') {
        $startParams.FilePath     = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $startParams.ArgumentList = "-NoProfile -ExecutionPolicy Bypass -File `"$TargetPath`"$TargetArgs"
    } elseif ($wrapExt -eq '.cmd' -or $wrapExt -eq '.bat') {
        $startParams.FilePath     = "$env:SystemRoot\System32\cmd.exe"
        $startParams.ArgumentList = ('/d /c call ' + [char]34 + $TargetPath + [char]34 + $TargetArgs)
    } else {
        $startParams.FilePath = $TargetPath
        $trimmedArgs = $TargetArgs.Trim()
        if ($trimmedArgs) { $startParams.ArgumentList = $trimmedArgs }
    }

    $proc = Start-Process @startParams
    return $proc.ExitCode
}
# <<< MODULE modular/lib/wrap_target.cmd

# >>> MODULE modular/steps/01_check_admin_dir.cmd
function Get-RtUserWritableReason {
    # Returns why standard users can change -Path, or '' when they cannot (or when it
    # cannot be told). Checks allow entries for Everyone, Authenticated Users, Users
    # and INTERACTIVE (by SID, so it works in every display language). A file counts
    # when they can write, delete or re-permission it; a folder when they can delete
    # its files or re-permission it. Fixed drives without NTFS or ReFS permissions
    # (FAT32, exFAT) count as writable; a removable USB stick does not, because the
    # README suggests running from one the technician keeps.
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return '' }
    $userSids = @('S-1-1-0', 'S-1-5-11', 'S-1-5-32-545', 'S-1-5-4')
    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        $root = [IO.Path]::GetPathRoot($item.FullName)
        if ($root -match '^[A-Za-z]:\\$') {
            $drv = New-Object IO.DriveInfo($root)
            if ($drv.IsReady -and $drv.DriveType -eq [IO.DriveType]::Fixed -and $drv.DriveFormat -notmatch '^(NTFS|ReFS)$') {
                return "the $($drv.DriveFormat) drive $($root.TrimEnd('\')) has no file permissions"
            }
        }
        $isDir = [bool]$item.PSIsContainer
        $fsr   = [Security.AccessControl.FileSystemRights]
        $mask  = if ($isDir) {
            [int]($fsr::DeleteSubdirectoriesAndFiles -bor $fsr::ChangePermissions -bor $fsr::TakeOwnership)
        } else {
            [int]($fsr::WriteData -bor $fsr::AppendData -bor $fsr::Delete -bor $fsr::ChangePermissions -bor $fsr::TakeOwnership)
        }
        $acl = Get-Acl -LiteralPath $item.FullName -ErrorAction Stop
        foreach ($ace in $acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
            if ($ace.AccessControlType -ne [Security.AccessControl.AccessControlType]::Allow) { continue }
            if (($ace.PropagationFlags -band [Security.AccessControl.PropagationFlags]::InheritOnly) -ne 0) { continue }
            $sid = $ace.IdentityReference.Value
            if ($userSids -notcontains $sid) { continue }
            if (([int]$ace.FileSystemRights -band $mask) -ne 0) {
                $who = try { $ace.IdentityReference.Translate([Security.Principal.NTAccount]).Value } catch { $sid }
                return "$who has $($ace.FileSystemRights) on $($item.FullName)"
            }
        }
    } catch {
        return ''
    }
    return ''
}

function Test-RtAdminAndLaunchDir {
    Write-RtLog '[Check 1/11] Checking Administrator rights...'
    if (-not (Test-ToolkitAdministrator)) {
        Show-RtNotice -ExitCode 1 -Lines @(
            '[ERROR] This script must run as Administrator.',
            'Right-click the script and choose "Run as administrator", or accept the UAC prompt the launcher shows.'
        )
    }
    Write-RtLog '  [PASS] Running as Administrator.'

    Write-RtLog '[Check 1b/11] Checking the launch folder...'
    $unsafePrefixes = @($env:USERPROFILE, $env:PUBLIC, $env:TEMP, "$env:SystemRoot\Temp") | Where-Object { $_ }
    $normDir = $ScriptDir.TrimEnd('\') + '\'
    foreach ($pfx in $unsafePrefixes) {
        if ($normDir.StartsWith(($pfx.TrimEnd('\') + '\'), [StringComparison]::OrdinalIgnoreCase)) {
            $script:UnsafeDir = $true
            break
        }
    }
    if (-not $script:UnsafeDir) {
        # Folders made at the root of C: (for example C:\Scripts) inherit write access
        # for Authenticated Users, so the folder and script permissions are read too.
        foreach ($p in @($ScriptPath, $ScriptDir)) {
            if ([string]::IsNullOrWhiteSpace($p)) { continue }
            $why = Get-RtUserWritableReason -Path $p
            if ($why) {
                $script:UnsafeDir = $true
                Write-RtLog "  [INFO] $why"
                break
            }
        }
    }
    if ($script:UnsafeDir) {
        Write-RtLog "  [WARN] Standard users can write to `"$ScriptDir`"."
        Write-RtLog '         An admin-only folder (for example C:\ProgramData\Scripts) is safer.'
        $ans = Read-RtTimedYesNo -Prompt 'Run from this folder anyway?' -Label 'Launch folder' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RtNotice -ExitCode 2 -Lines @(
                '[STOPPED] The script was started from a folder that standard users can write to.',
                "Location: $ScriptDir",
                'Move it to an administrator-only folder and run it again.'
            )
        }
        Write-RtLog '  [INFO] Continuing without a log file (logs are written only next to the script).'
    } else {
        Write-RtLog "  [PASS] Standard users cannot change `"$ScriptDir`" or the script."
    }

    Initialize-RtSessionLog
    $g = $script:Guards
    if ($g) {
        $qe = if ($g.QuickEditOff) { 'QuickEdit off (a stray click cannot pause the run)' } else { 'QuickEdit unchanged' }
        $sl = if ($g.SleepGuard) { 'sleep blocked while running' } else { 'sleep not blocked' }
        $ns = if ($g.NoScroll) { 'no-scroll screen on (full output is replayed at the end)' } else { 'normal scrolling' }
        Write-RtLog "[Console] $($g.Host): $qe, $sl, $ns."
    }
}
# <<< MODULE modular/steps/01_check_admin_dir.cmd

# >>> MODULE modular/steps/02_os_info.cmd
function Get-RtInstalledOsInfo {
    Write-RtLog '[System Info] Reading the installed Windows edition, build and memory...'
    $os = Get-ToolkitOsInfo
    $osCim = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction SilentlyContinue
    $caption = "$(Get-ToolkitSafeProperty $osCim 'Caption')".Trim()

    $script:OsName     = if ($caption) { $caption } else { $os.ProductName }
    $script:OsEdition  = "$($os.EditionId)"
    $script:OsVersion  = if ($os.DisplayVersion) { "$($os.DisplayVersion)" } else { 'N/A' }
    $script:OsBuildInt = [int]$os.Build
    $script:OsBuild    = "$($os.Build)"
    $script:OsUbr      = if ($os.Ubr -ge 0) { "$($os.Ubr)" } else { 'N/A' }
    $script:OsType     = "$($os.InstallationType)"
    $script:OsFamily   = if ($os.Family -eq 'Windows Server') { 'Windows Server' } elseif ($script:OsBuildInt -ge 22000) { 'Windows 11' } else { 'Windows 10' }

    Write-RtLog "  OS family        : $($script:OsFamily)"
    Write-RtLog "  OS name          : $($script:OsName)"
    Write-RtLog "  EditionID        : $($script:OsEdition)"
    Write-RtLog "  Version          : $($script:OsVersion)"
    Write-RtLog "  Build            : $($os.FullBuild) ($($os.Architecture))"
    Write-RtLog "  InstallationType : $($script:OsType)"
    if ($script:OsFamily -eq 'Windows Server') {
        Write-RtLog '  [NOTE] Windows Server detected. The toolkit is written for Windows 10 and 11 clients; the DISM and SFC steps are the same.'
    }
    if ($script:OsEdition -match 'Enterprise|Education|IoT') {
        Write-RtLog "  [NOTE] $($script:OsEdition): consumer Home/Pro USB media does not contain this edition."
    }
    $mem = Test-ToolkitFreeMemory -MinimumMB 1024 -RecommendedMB 2048 -Purpose 'DISM and SFC'
    Write-RtLogOnly "  Memory           : $($mem.Level) - $($mem.Message)"
}
# <<< MODULE modular/steps/02_os_info.cmd

# >>> MODULE modular/steps/03_check_runtime_locks.cmd
function Test-RtRuntimeAndLocks {
    $osLabel = $script:OsFamily
    Write-RtLog '[Check 2/11] Checking for Windows PE / WinRE and Safe Mode...'
    if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\MiniNT') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] Windows PE / WinRE detected (MiniNT key present).',
            "DISM /Online does not work here (error 50). Boot into normal $osLabel and run it again."
        )
    }
    if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\SafeBoot\Option') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] Safe Mode detected.',
            "Windows cannot be repaired online in Safe Mode. Boot into normal $osLabel and run it again."
        )
    }
    Write-RtLog '  [PASS] Normal Windows session.'

    Write-RtLog '[Check 3/11] Checking for DISM, SFC or TiWorker already running...'
    if (Get-Process -Name 'dism' -ErrorAction SilentlyContinue) {
        Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Another DISM process is running.', 'Wait for it to finish, then run this script again.')
    }
    if (Get-Process -Name 'sfc' -ErrorAction SilentlyContinue) {
        Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Another SFC scan is running.', 'Wait for it to finish, then run this script again.')
    }
    if (-not (Get-Process -Name 'TiWorker' -ErrorAction SilentlyContinue)) {
        Write-RtLog '  [PASS] No DISM, SFC or TiWorker process running.'
        return
    }
    Write-RtLog '  [WARN] TiWorker.exe (Windows Modules Installer Worker) is running; Windows Update may be installing something.'
    $ok = Confirm-RtRiskyStep -Word 'CONTINUE' -Prompt 'Run the repair while Windows servicing is busy?' -Details @(
        'DISM and Windows Update both lock the component store. Running both can make DISM fail.',
        'Safer: let Windows Update finish, restart if it asks, then run this script.'
    )
    if (-not $ok) {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] Windows Modules Installer Worker (TiWorker.exe) is busy.',
            'Let Windows Update finish (and restart if it asks), then run this script again.'
        )
    }
}
# <<< MODULE modular/steps/03_check_runtime_locks.cmd

# >>> MODULE modular/steps/04_check_disk_reboot.cmd
function Test-RtDiskAndReboot {
    Write-RtLog "[Check 4/11] Checking the NTFS dirty bit on $env:SystemDrive..."
    $fsOut = & "$script:SysDir\fsutil.exe" dirty query $env:SystemDrive 2>&1
    Write-RtLogOnly "  [fsutil] $($fsOut -join ' ')"
    $vol      = Get-CimInstance -ClassName Win32_Volume -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction SilentlyContinue
    $dirtyVal = Get-ToolkitSafeProperty $vol 'DirtyBitSet' $null

    if ($null -eq $dirtyVal) {
        Write-RtLog "  [WARN] Win32_Volume did not return DirtyBitSet for $env:SystemDrive. fsutil said: $($fsOut -join ' ')"
        $ans = Read-RtTimedYesNo -Prompt 'The dirty bit could not be confirmed. Continue anyway?' -Label 'Dirty bit unknown' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RtNotice -ExitCode 2 -Lines @(
                "[STOPPED] Could not confirm the file system state of $env:SystemDrive.",
                "Check 'fsutil dirty query $env:SystemDrive' and WMI health, then run the script again."
            )
        }
    } elseif ($dirtyVal -eq $true) {
        Write-RtLog "  [WARN] $env:SystemDrive is marked dirty: the file system needs chkdsk before servicing."
        $ok = Confirm-RtRiskyStep -Word 'CONTINUE' -Prompt "Run DISM and SFC even though $env:SystemDrive needs chkdsk?" -Details @(
            'Servicing a damaged file system can make the damage worse.',
            "Safer: run chkdsk $env:SystemDrive /f, restart, then run this script."
        )
        if (-not $ok) {
            Show-RtNotice -ExitCode 2 -Lines @(
                "[STOPPED] $env:SystemDrive is marked dirty. Repair the file system first.",
                "Run: chkdsk $env:SystemDrive /f   then restart, then run this script again."
            )
        }
    } else {
        Write-RtLog "  [PASS] $env:SystemDrive is clean."
    }

    Write-RtLog '[Check 5/11] Checking for a pending servicing restart...'
    $pending = Get-ToolkitPendingReboot
    if ($pending.PendingFileRenameCount -gt 0) {
        Write-RtLogOnly "  [INFO] PendingFileRenameOperations has $($pending.PendingFileRenameCount) entries (not treated as a pending restart; many installers leave them)."
    }
    if (-not $pending.RebootPending) {
        Write-RtLog '  [PASS] No pending servicing restart.'
        return
    }
    foreach ($reason in $pending.Reasons) { Write-RtLog "  [WARN] Pending restart: $reason" }
    Write-RtLog '  A pending restart can make DISM fail or undo its work. Restarting first is recommended.'
    if (Request-RtRestart -Reason 'A servicing restart is pending') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] A restart is scheduled to finish pending servicing.',
            'Run this script again after the PC restarts.'
        )
    }
    $ans = Read-RtTimedYesNo -Prompt 'Continue without restarting?' -Label 'Pending restart' -TimeoutSeconds 60 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] A servicing restart is pending.',
            'Restart the PC, then run this script again.'
        )
    }
    Write-RtLog '  [INFO] Continuing with a restart pending (your choice).'
}
# <<< MODULE modular/steps/04_check_disk_reboot.cmd

# >>> MODULE modular/steps/05_discover_media.cmd
function Find-RtLocalMediaCandidate {
    $foundMedia = $null; $foundType = $null; $foundSwm = $null; $swmPattern = $null
    $archSub = if ([Environment]::Is64BitOperatingSystem) { 'x64' } else { 'x86' }
    foreach ($drv in ([IO.DriveInfo]::GetDrives() | Where-Object { $_.Name -match '^[D-Z]:\\$' })) {
        $ltr = $drv.Name.Substring(0,2)
        if (-not $drv.IsReady) {
            Write-RtLogOnly "  [Drive] $ltr ($($drv.DriveType), not ready)"
            continue
        }
        Write-RtLogOnly "  [Drive] $ltr ($($drv.DriveType), $($drv.DriveFormat))"
        if ($foundMedia) { continue }

        foreach ($cand in @(
            @{ Path = "$ltr\sources\install.wim";          Type = 'WIM' },
            @{ Path = "$ltr\sources\install.esd";          Type = 'ESD' },
            @{ Path = "$ltr\$archSub\sources\install.wim"; Type = 'WIM' },
            @{ Path = "$ltr\$archSub\sources\install.esd"; Type = 'ESD' }
        )) {
            if (Test-Path -LiteralPath $cand.Path) {
                $foundMedia = $cand.Path
                $foundType  = $cand.Type
                Write-RtLog "    [FOUND] $($cand.Path)"
                break
            }
        }
        if ($foundMedia -or $foundSwm) { continue }

        foreach ($swm in @("$ltr\sources\install.swm", "$ltr\$archSub\sources\install.swm")) {
            if (Test-Path -LiteralPath $swm) {
                $foundSwm   = $swm
                $swmPattern = Join-Path ([IO.Path]::GetDirectoryName($swm)) 'install*.swm'
                Write-RtLog "    [FOUND] Split image $swm"
                break
            }
        }
    }
    return [PSCustomObject]@{
        MediaPath  = $foundMedia
        MediaType  = $foundType
        SwmPath    = $foundSwm
        SwmPattern = $swmPattern
    }
}

function Resolve-RtSource {
    $osLabel = $script:OsFamily
    Write-RtLog "[Check 6/11] Looking for $osLabel USB or mounted ISO media on drives D: to Z:..."
    $scan         = Find-RtLocalMediaCandidate
    $selectedFile = $null
    $isSplitSwm   = $false

    if ($scan.MediaPath) {
        $ans = Read-RtTimedYesNo -Prompt "Use $($scan.MediaPath) as the repair source instead of Windows Update?" -Label 'Local media' -TimeoutSeconds 90 -Default 'N'
        if ($ans -eq 'Y') { $selectedFile = $scan.MediaPath }
        elseif ($ans -eq 'CANCEL') { Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Cancelled while choosing the repair source.') }
    } elseif ($scan.SwmPath) {
        $ans = Read-RtTimedYesNo -Prompt "Export one edition from the split image $($scan.SwmPath) to a temporary file on $env:SystemDrive and use it?" -Label 'Split image' -TimeoutSeconds 90 -Default 'N'
        if ($ans -eq 'Y') { $selectedFile = $scan.SwmPath; $isSplitSwm = $true }
        elseif ($ans -eq 'CANCEL') { Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Cancelled while choosing the repair source.') }
    } else {
        Write-RtLog '  [PASS] No install media found; Windows Update will be the repair source.'
    }

    if (-not $selectedFile) {
        return [PSCustomObject]@{ UseLocalMedia = $false; DismSourceArg = $null }
    }

    $images = @(Get-RtWindowsImageCompat -ImagePath $selectedFile)
    if ($images.Count -eq 0) {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] DISM listed no editions in $selectedFile.",
            "Check the media with: dism /Get-WimInfo /WimFile:`"$selectedFile`"",
            'Use other media, or run again without media to use Windows Update.'
        )
    }
    foreach ($img in $images) {
        Write-RtLog ('    Index {0}: {1}' -f $img.ImageIndex, $img.ImageName)
    }

    $matchPattern = switch ($script:OsEdition) {
        'CoreSingleLanguage'       { 'Home Single Language' }
        'CoreCountrySpecific'      { 'Home China' }
        'CoreN'                    { 'Home N' }
        'Core'                     { 'Home' }
        'ProfessionalWorkstation'  { 'Pro for Workstations' }
        'ProfessionalWorkstationN' { 'Pro N for Workstations' }
        'ProfessionalEducation'    { 'Pro Education' }
        'ProfessionalEducationN'   { 'Pro Education N' }
        'ProfessionalN'            { 'Pro N' }
        'Professional'             { 'Pro' }
        'EnterpriseSN'             { 'Enterprise N LTSC|Enterprise N LTSB' }
        'EnterpriseS'              { 'Enterprise LTSC|Enterprise LTSB' }
        'IoTEnterpriseS'           { 'IoT Enterprise LTSC' }
        'EnterpriseN'              { 'Enterprise N' }
        'EducationN'               { 'Education N' }
        default                    { [regex]::Escape($script:OsEdition) }
    }

    $defaultIdx = 1
    $matchedImg = $images | Where-Object { $_.ImageName -match "(^|\s)($matchPattern)$" } | Select-Object -First 1
    if (-not $matchedImg) {
        $matchedImg = $images | Where-Object { $_.ImageName -match "($matchPattern)" } | Select-Object -First 1
    }
    if ($matchedImg) { $defaultIdx = [int]$matchedImg.ImageIndex }
    Write-RtLog "  [Match] Suggested index for $($script:OsEdition): $defaultIdx"

    $validIndices = @($images | ForEach-Object { [int]$_.ImageIndex })
    $chosenIdx    = Read-RtTimedIndex -Prompt 'Index of the edition that matches this PC' -Label 'Image index' -ValidIndices $validIndices -DefaultIndex $defaultIdx -TimeoutSeconds 90
    if ($chosenIdx -lt 0) {
        Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Cancelled while choosing the image index.')
    }
    if ($validIndices -notcontains $chosenIdx) {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] Index $chosenIdx is not in this image.",
            "Valid indexes: $($validIndices -join ', '). Run the script again and pick one of them."
        )
    }

    $detail  = Get-RtWindowsImageCompat -ImagePath $selectedFile -Index $chosenIdx
    $spBuild = Get-ToolkitSafeProperty $detail 'SPBuild' 'N/A'
    Write-RtLog "  [Selected] Index $($detail.ImageIndex): $($detail.ImageName), version $($detail.Version), service pack build $spBuild"

    $osBuildInt    = $script:OsBuildInt
    $mediaBuildInt = 0
    [version]$mediaVer = $null
    if ([version]::TryParse("$($detail.Version)", [ref]$mediaVer)) { $mediaBuildInt = $mediaVer.Build }

    # Builds that share one servicing branch through an enablement package
    $branches = @(@(18362, 18363), @(19041, 19045), @(22621, 22631), @(26100, 26200))
    $buildDiffers     = $false
    $sharedEnablement = $false
    if ($osBuildInt -gt 0 -and $mediaBuildInt -gt 0 -and $mediaBuildInt -ne $osBuildInt) {
        foreach ($b in $branches) {
            if ($osBuildInt -ge $b[0] -and $osBuildInt -le $b[1] -and $mediaBuildInt -ge $b[0] -and $mediaBuildInt -le $b[1]) { $sharedEnablement = $true }
        }
        if (-not $sharedEnablement) { $buildDiffers = $true }
    } elseif ($osBuildInt -gt 0 -and $mediaBuildInt -eq 0) {
        $buildDiffers = ("$($detail.Version)" -notlike "*$osBuildInt*")
    }

    if ($sharedEnablement) {
        Write-RtLog "  [INFO] Media build $mediaBuildInt and installed build $osBuildInt share one servicing branch (enablement package)."
        Write-RtLog '         If DISM still reports 0x800F081F, the media is older than the installed updates: use newer media or Windows Update.'
    }

    $mismatch = $false
    if ($buildDiffers) {
        $mismatch = $true
        Write-RtLog "  [WARN] Media version $($detail.Version) does not match installed build $($script:OsBuild)."
        if (($osBuildInt -ge 22000 -and $mediaBuildInt -gt 0 -and $mediaBuildInt -lt 22000) -or ($osBuildInt -gt 0 -and $osBuildInt -lt 22000 -and $mediaBuildInt -ge 22000)) {
            Write-RtLog '  [WARN] The media and the installed system are different Windows generations (Windows 10 and Windows 11).'
        }
    }
    if ($osBuildInt -ge 26100) {
        Write-RtLog '  [NOTE] Windows 11 24H2 and later use checkpoint cumulative updates; media older than the installed update level can fail with 0x800F081F or 0x800F0915.'
    }
    if ($script:OsEdition -match 'Enterprise|Education|IoT' -and $detail.ImageName -notmatch 'Enterprise|Education|Business|IoT') {
        $mismatch = $true
        Write-RtLog "  [WARN] Installed edition $($script:OsEdition) is not in the selected image ($($detail.ImageName))."
    }
    if ($mismatch) {
        $ok = Confirm-RtRiskyStep -Word 'CONTINUE' -Prompt 'Repair from media that does not match this PC?' -Details @(
            "Installed: $($script:OsName) ($($script:OsEdition), build $($script:OsBuild))",
            "Selected : $($detail.ImageName) (version $($detail.Version))",
            'Mismatched media usually fails with 0x800F081F and can install wrong file versions.'
        )
        if (-not $ok) {
            Show-RtNotice -ExitCode 2 -Lines @(
                '[STOPPED] The selected media does not match the installed Windows.',
                "Use matching $osLabel media, or run again without media to use Windows Update."
            )
        }
    }

    if ($isSplitSwm) {
        # Leftovers from an interrupted earlier run (plain files only, never links) are removed first.
        Get-ChildItem -LiteralPath "$env:SystemRoot\Temp" -Filter 'dism_usb_source*.wim' -Force -ErrorAction SilentlyContinue |
            Where-Object { -not $_.PSIsContainer -and -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } |
            ForEach-Object {
                Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
                if (-not (Test-Path -LiteralPath $_.FullName)) { Write-RtLog "  [Cleanup] Removed a temporary image left by an earlier run: $($_.FullName)" }
            }
        $sysDriveLtr = $env:SystemDrive.Substring(0,1)
        $freeGb      = [int][Math]::Floor((Get-PSDrive -Name $sysDriveLtr -PSProvider FileSystem).Free / 1GB)
        Write-RtLog "  [Disk] $freeGb GB free on $env:SystemDrive (8 GB recommended for the export)."
        if ($freeGb -lt 8) {
            $ans = Read-RtTimedYesNo -Prompt "Only $freeGb GB free for the temporary image. Continue anyway?" -Label 'Low space for export' -TimeoutSeconds 90 -Default 'N'
            if ($ans -ne 'Y') {
                Show-RtNotice -ExitCode 2 -Lines @(
                    "[STOPPED] Not enough free space ($freeGb GB) to export the split image.",
                    "Free at least 8 GB on $env:SystemDrive, or run again without media to use Windows Update."
                )
            }
        }
        # A new name every run: /Export-Image appends to an existing .wim, so a stale
        # file left by an earlier run would shift the exported edition off index 1.
        $script:TempWim = Join-Path "$env:SystemRoot\Temp" ('dism_usb_source_{0}.wim' -f [Guid]::NewGuid().ToString('N'))
        $exportArgs = '/English /Export-Image /SourceImageFile:"{0}" /SWMFile:"{1}" /SourceIndex:{2} /DestinationImageFile:"{3}" /CheckIntegrity' -f $selectedFile, $scan.SwmPattern, $chosenIdx, $script:TempWim
        $exp = Invoke-RtNativeTool -FilePath "$script:SysDir\dism.exe" -Arguments $exportArgs -Activity 'Exporting the split image'
        if ($exp.ExitCode -ne 0) { Invoke-RtDismFailure -Code $exp.ExitCode }
        $dismSourceArg = "/Source:WIM:$($script:TempWim):1"
    } else {
        $dismSourceArg = "/Source:$($scan.MediaType):${selectedFile}:${chosenIdx}"
    }

    Write-RtLog "  [PASS] Repair source: $dismSourceArg /LimitAccess"
    return [PSCustomObject]@{ UseLocalMedia = $true; DismSourceArg = $dismSourceArg }
}
# <<< MODULE modular/steps/05_discover_media.cmd

# >>> MODULE modular/steps/06_check_services.cmd
function Get-RtServiceStartTypeCompat {
    param($ServiceObj, [Parameter(Mandatory)][string]$ServiceName)
    $st = Get-ToolkitSafeProperty $ServiceObj 'StartType' ''
    if ("$st" -ne '') { return "$st" }
    # Windows 10 1507 ships .NET Framework 4.6.0; ServiceController.StartType arrived in 4.6.1.
    $regSvc   = Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Services\$ServiceName" -Name 'Start' -ErrorAction SilentlyContinue
    $startVal = Get-ToolkitSafeProperty $regSvc 'Start' $null
    if ($null -ne $startVal) {
        switch ([int]$startVal) {
            0 { return 'Boot' }
            1 { return 'System' }
            2 { return 'Automatic' }
            3 { return 'Manual' }
            4 { return 'Disabled' }
        }
    }
    $cimSvc  = Get-CimInstance -ClassName Win32_Service -Filter "Name='$ServiceName'" -ErrorAction SilentlyContinue
    $cimMode = "$(Get-ToolkitSafeProperty $cimSvc 'StartMode' '')"
    if ($cimMode) { return $cimMode }
    return 'Missing'
}

function Test-RtServicingServices {
    param([bool]$UseLocalMedia)
    $osLabel = $script:OsFamily
    Write-RtLog '[Check 7/11] Checking the servicing services...'
    $svcNames = @('TrustedInstaller', 'CryptSvc')
    if (-not $UseLocalMedia) { $svcNames += @('wuauserv', 'BITS') }
    foreach ($svcName in $svcNames) {
        $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        $st  = Get-RtServiceStartTypeCompat -ServiceObj $svc -ServiceName $svcName
        $ss  = Get-ToolkitSafeProperty $svc 'Status' 'Missing'
        Write-RtLog "  [$svcName] StartType=$st Status=$ss"
        if (-not $svc -or $st -eq 'Disabled') {
            Show-RtNotice -ExitCode 2 -Lines @(
                "[STOPPED] The service '$svcName' is disabled or missing.",
                "Set '$svcName' back to its default start type in services.msc, or attach matching $osLabel media.",
                'Then run this script again.'
            )
        }
    }
    if ($UseLocalMedia) {
        Write-RtLog '  [PASS] Servicing services are enabled.'
        return
    }
    if ((Get-Service -Name 'wuauserv').Status -ne 'Running') {
        Write-RtLog '  [INFO] Starting the Windows Update service (wuauserv)...'
        try { Start-Service -Name 'wuauserv' -ErrorAction Stop } catch {
            Show-RtNotice -ExitCode 2 -Lines @(
                '[STOPPED] The Windows Update service (wuauserv) would not start.',
                "Check Event Viewer (System log), or attach matching $osLabel media and run again."
            )
        }
    }
    Write-RtLog '  [PASS] Servicing services are enabled and Windows Update is running.'
}
# <<< MODULE modular/steps/06_check_services.cmd

# >>> MODULE modular/steps/07_check_wsus_ncsi.cmd
function Test-RtWsusAndInternet {
    param([bool]$UseLocalMedia)
    $osLabel = $script:OsFamily
    if ($UseLocalMedia) {
        Write-RtLog '[Check 8/11] [SKIP] Local media in use; WSUS policy does not apply.'
        Write-RtLog '[Check 9/11] [SKIP] Local media in use; internet check not needed.'
        return
    }

    Write-RtLog '[Check 8/11] Checking WSUS policy (UseWUServer and RepairContentServerSource)...'
    $au    = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -Name 'UseWUServer' -ErrorAction SilentlyContinue
    $srv   = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Servicing' -Name 'RepairContentServerSource' -ErrorAction SilentlyContinue
    $useWu = Get-ToolkitSafeProperty $au 'UseWUServer' 0
    $rcss  = Get-ToolkitSafeProperty $srv 'RepairContentServerSource' 0
    if ($useWu -eq 1 -and $rcss -eq 2) {
        Write-RtLog '  [PASS] WSUS is configured, and RepairContentServerSource=2 lets DISM download repair content from Windows Update.'
    } elseif ($useWu -eq 1) {
        Write-RtLog '  [WARN] WSUS is configured (UseWUServer=1) without RepairContentServerSource=2. DISM may fail with 0x800F081F or 0x800F0954.'
        $ans = Read-RtTimedYesNo -Prompt 'Try the Windows Update repair anyway?' -Label 'WSUS policy' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RtNotice -ExitCode 2 -Lines @(
                '[STOPPED] WSUS policy would likely block the repair download.',
                "Attach matching $osLabel media and run again, or enable the Group Policy 'Specify settings for optional component installation and component repair'."
            )
        }
    } else {
        Write-RtLog '  [PASS] No WSUS redirect.'
    }

    Write-RtLog '[Check 9/11] Checking internet access to Microsoft (NCSI test endpoints)...'
    $ncsiOk      = $false
    $ncsiMatched = ''
    # Invoke-WebRequest in Windows PowerShell 5.1 draws its own progress bar; keep it off the screen.
    $ProgressPreference = 'SilentlyContinue'
    foreach ($ep in @(
        @{ Uri = 'http://www.msftconnecttest.com/connecttest.txt'; Expect = 'Microsoft Connect Test' },
        @{ Uri = 'http://www.msftncsi.com/ncsi.txt';               Expect = 'Microsoft NCSI' }
    )) {
        try {
            $resp = Invoke-WebRequest -Uri $ep.Uri -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            if ($resp.StatusCode -eq 200 -and "$($resp.Content)" -like "*$($ep.Expect)*") {
                $ncsiOk      = $true
                $ncsiMatched = $ep.Uri
                break
            }
        } catch {}
    }
    if ($ncsiOk) {
        Write-RtLog "  [PASS] Reached $ncsiMatched."
        return
    }
    Write-RtLog '  [WARN] Could not reach the Microsoft test endpoints (offline, proxy, or captive portal).'
    $ans = Read-RtTimedYesNo -Prompt 'Continue without confirmed internet access?' -Label 'Internet access' -TimeoutSeconds 90 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] No confirmed connection to Microsoft.',
            "Check internet, proxy and firewall access, or attach matching $osLabel media and run again."
        )
    }
}
# <<< MODULE modular/steps/07_check_wsus_ncsi.cmd

# >>> MODULE modular/steps/08_check_power_disk.cmd
function Test-RtPowerAndDisk {
    Write-RtLog '[Check 10/11] Checking the power source...'
    $power = Get-ToolkitPowerSource
    Write-RtLogOnly "  [Power] $($power.State) via $($power.Source): $($power.Detail)"
    if ($power.State -eq 'OnBattery') {
        $chargeText = if ($power.ChargePercent -ge 0) { " ($($power.ChargePercent)% charged)" } else { '' }
        Write-RtLog "  [WARN] Running on battery$chargeText."
        $ok = Confirm-RtRiskyStep -Word 'CONTINUE' -Prompt 'Run the repair on battery power?' -Details @(
            'If the battery runs out while DISM or SFC is writing system files, Windows can be left damaged.',
            'Safer: plug in the charger first.'
        )
        if (-not $ok) {
            Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] The PC is on battery power.', 'Plug in the charger and run the script again.')
        }
    } elseif ($power.State -eq 'Unknown') {
        Write-RtLog "  [WARN] Power source unknown: $($power.Detail) Keep the PC plugged in during the repair."
    } else {
        Write-RtLog "  [PASS] $($power.Detail)"
    }

    Write-RtLog "[Check 11/11] Checking free space on $env:SystemDrive (5 GB minimum)..."
    $driveLtr = $env:SystemDrive.Substring(0,1)
    $freeGb   = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
    if ($freeGb -ge 5) {
        Write-RtLog "  [PASS] $freeGb GB free on $env:SystemDrive."
        return
    }

    Write-RtLog "  [WARN] Only $freeGb GB free on $env:SystemDrive."
    $ok = Confirm-RtRiskyStep -Word 'REPAIR' -Prompt 'Run DISM component store cleanup to free space?' -Details @(
        'Cleanup (StartComponentCleanup) permanently removes superseded update files.',
        'Updates installed before the cleanup can no longer be uninstalled.'
    )
    if ($ok) {
        [void](Invoke-RtDismImageOp -Operation 'AnalyzeComponentStore')
        $cln = Invoke-RtDismImageOp -Operation 'StartComponentCleanup'
        if ($cln.RestartNeeded) { Write-RtLog '  [INFO] Windows wants a restart to finish the cleanup; it is offered at the end.' }
        $freeGb = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
        Write-RtLog "  [INFO] $freeGb GB free on $env:SystemDrive after cleanup."
        if ($freeGb -ge 5) { return }
    }
    $cont = Read-RtTimedYesNo -Prompt "Continue with only $freeGb GB free?" -Label 'Low disk space' -TimeoutSeconds 90 -Default 'N'
    if ($cont -ne 'Y') {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] Only $freeGb GB free on $env:SystemDrive.",
            "Free at least 5 GB on $env:SystemDrive and run the script again."
        )
    }
}
# <<< MODULE modular/steps/08_check_power_disk.cmd

# >>> MODULE modular/steps/09_dism_health_scan.cmd
function Invoke-RtHealthScan {
    Start-RtStage -Index 4 -Name 'DISM CheckHealth'
    $chRes = Invoke-RtDismImageOp -Operation 'CheckHealth'
    Complete-RtStage -Result "Component store: $($chRes.ImageHealthState)"

    Wait-RtSkippableSeconds -Seconds 10 -NextStepLabel 'DISM ScanHealth'
    Start-RtStage -Index 5 -Name 'DISM ScanHealth'
    Write-RtLog '  ScanHealth reads the whole component store. It often takes 5 to 20 minutes.'
    $scRes = Invoke-RtDismImageOp -Operation 'ScanHealth'
    Complete-RtStage -Result "Component store: $($scRes.ImageHealthState)"

    if ($scRes.ImageHealthState -eq 'Healthy') {
        Write-RtLog '[PASS] ScanHealth found no component store corruption.'
        $ok = Confirm-RtRiskyStep -Word 'REPAIR' -Prompt 'No corruption was found. Run DISM RestoreHealth and sfc /scannow anyway?' -Details @(
            'Not needed in most cases. SFC can still find damaged files that DISM does not check.',
            'Leave this empty (or wait) to finish now without changing anything.'
        )
        if (-not $ok) {
            Write-RtLog '[DONE] No repairs were needed.'
            return $false
        }
        return $true
    }

    Write-RtLog "[WARN] ScanHealth result: $($scRes.ImageHealthState). A repair is recommended."
    if ($scRes.ImageHealthState -eq 'NonRepairable') {
        Write-RtLog '  [WARN] DISM reports that the component store cannot be repaired. RestoreHealth may still fail;'
        Write-RtLog '         if it does, an in-place repair upgrade (keeps files and apps) is the next step.'
    } elseif ($scRes.ImageHealthState -eq 'Unknown') {
        Write-RtLog '  [INFO] The ScanHealth result text was not recognised; the full DISM output is in the session log.'
    }
    $ok = Confirm-RtRiskyStep -Word 'REPAIR' -Prompt 'Repair Windows now with DISM RestoreHealth and sfc /scannow?' -Details @(
        'DISM replaces damaged component store files; SFC then replaces damaged protected system files.',
        'This changes system files. It usually takes 15 to 60 minutes. Keep the PC plugged in.'
    )
    if (-not $ok) {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] ScanHealth reported '$($scRes.ImageHealthState)' and the repair was not confirmed.",
            'Run the script again and type REPAIR when asked. For unattended runs set TOOLKIT_CONFIRM=REPAIR first.'
        )
    }
    return $true
}
# <<< MODULE modular/steps/09_dism_health_scan.cmd

# >>> MODULE modular/steps/10_dism_restore.cmd
function Invoke-RtRestoreHealth {
    param(
        [bool]$UseLocalMedia,
        [string]$DismSourceArg
    )
    Wait-RtSkippableSeconds -Seconds 10 -NextStepLabel 'DISM RestoreHealth'
    $rhMode = if ($UseLocalMedia) { 'local media' } else { 'Windows Update' }
    Start-RtStage -Index 6 -Name "DISM RestoreHealth ($rhMode)"
    Write-RtLog '  RestoreHealth can stay on one percentage for several minutes. The live status line and the window title show it is still working.'
    $srcArgs = if ($UseLocalMedia) { "$DismSourceArg /LimitAccess" } else { '' }
    $rhRes = Invoke-RtDismImageOp -Operation 'RestoreHealth' -SourceArgs $srcArgs
    $rhNote = if ($rhRes.RestartNeeded) { 'Repaired; restart needed' } else { 'Repaired' }
    Complete-RtStage -Result $rhNote
}
# <<< MODULE modular/steps/10_dism_restore.cmd

# >>> MODULE modular/steps/11_sfc_finalize.cmd
function Get-RtSfcCbsSummary {
    # Reads the [SR] lines that SFC wrote to CBS.log since -Since. CBS.log is always
    # English, so this works on every display language; sfc.exe's own console
    # output is translated and is only matched in English.
    # Line format: "yyyy-MM-dd HH:mm:ss, Info  CSI  00000008 [SR] <text>" (local time).
    param(
        [Parameter(Mandatory)][datetime]$Since,
        [string]$Path = "$env:SystemRoot\Logs\CBS\CBS.log"
    )
    $r = [ordered]@{ Found = $false; Lines = @(); Verified = $false; Repaired = 0; CannotRepair = 0 }
    if (-not (Test-Path -LiteralPath $Path)) { return [PSCustomObject]$r }
    $cutoff = $Since.AddSeconds(-5)
    $lines  = New-Object System.Collections.Generic.List[string]
    $reader = $null
    try {
        $fs     = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
        $reader = New-Object IO.StreamReader($fs, $true)
        while ($null -ne ($ln = $reader.ReadLine())) {
            if ($ln.IndexOf('[SR]') -lt 0) { continue }
            if ($ln -notmatch '^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})') { continue }
            $ts = [datetime]::MinValue
            if (-not [datetime]::TryParseExact($Matches[1], 'yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$ts)) { continue }
            if ($ts -lt $cutoff) { continue }
            $lines.Add($ln)
        }
    } catch {
        return [PSCustomObject]$r
    } finally {
        if ($null -ne $reader) { $reader.Dispose() }
    }
    $r.Found = ($lines.Count -gt 0)
    $r.Lines = [string[]]$lines.ToArray()
    # SFC logs one file several times (detection pass, repair pass), so files are
    # counted once each, by the quoted file name when the line has one.
    $repairedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $failedSet   = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($ln in $lines) {
        $key = $ln.Substring($ln.IndexOf('[SR]'))
        if ($key -match '"([^"]+)"') { $key = $Matches[1] }
        if ($ln -match '\[SR\] Verify complete') { $r.Verified = $true }
        if ($ln -match '\[SR\] (Cannot repair member file|Could not reproject corrupted file)') { [void]$failedSet.Add($key) }
        elseif ($ln -match '\[SR\] (Repairing corrupted file|Repaired file)') { [void]$repairedSet.Add($key) }
    }
    $r.CannotRepair = $failedSet.Count
    $r.Repaired = @($repairedSet | Where-Object { -not $failedSet.Contains($_) }).Count
    return [PSCustomObject]$r
}

function Invoke-RtSfcScan {
    Wait-RtSkippableSeconds -Seconds 10 -NextStepLabel 'System File Checker'
    Start-RtStage -Index 7 -Name 'System File Checker (sfc /scannow)'
    $sfcStart = Get-Date
    $sfc = Invoke-RtNativeTool -FilePath "$script:SysDir\sfc.exe" -Arguments '/scannow' -Activity 'sfc /scannow'
    $cbs = Get-RtSfcCbsSummary -Since $sfcStart
    $joined = ($sfc.Lines -join "`n")
    $problem = $false
    if ($joined -match 'did not find any integrity violations') {
        $outcome = 'No integrity violations'
    } elseif ($joined -match 'successfully repaired') {
        $outcome = 'Damaged files found and repaired'
    } elseif ($joined -match 'unable to fix some') {
        $outcome = 'Damaged files found; some could not be repaired'
        $problem = $true
    } elseif ($joined -match 'could not perform the requested operation') {
        $outcome = 'SFC could not run the scan'
        $problem = $true
    } elseif ($cbs.CannotRepair -gt 0) {
        $outcome = "Damaged files found; $($cbs.CannotRepair) could not be repaired (from CBS.log)"
        $problem = $true
    } elseif ($cbs.Repaired -gt 0) {
        $outcome = 'Damaged files found and repaired (from CBS.log)'
    } elseif ($cbs.Verified) {
        $outcome = 'No integrity violations (from CBS.log)'
    } elseif ($sfc.ExitCode -eq 0) {
        $outcome = 'Finished (details in CBS.log)'
    } else {
        $outcome = "Finished with exit code $($sfc.ExitCode) (details in CBS.log)"
        $problem = $true
    }
    Complete-RtStage -Result $outcome

    if ($cbs.Found) {
        Write-RtLogOnly ('[Info] CBS.log [SR] lines from this scan: {0} repaired, {1} could not be repaired. Last 15:' -f $cbs.Repaired, $cbs.CannotRepair)
        @($cbs.Lines) | Select-Object -Last 15 | ForEach-Object { Write-RtLogOnly "  [CBS-SR] $_" }
    } else {
        Write-RtLogOnly '[Info] No [SR] lines from this scan were found in CBS.log.'
    }
    return [PSCustomObject]@{ Outcome = $outcome; Problem = $problem }
}

function Complete-RtRun {
    param(
        [bool]$RepairsRan,
        $SfcResult = $null
    )
    Write-RtSummary
    if ($script:RestartRequired) {
        [void](Request-RtRestart -Reason 'Windows needs a restart to finish the repair')
    } elseif ($RepairsRan) {
        [void](Request-RtRestart -Reason 'A restart is recommended after repairs')
    }
    if ($null -ne $SfcResult -and $SfcResult.Problem) {
        Show-RtNotice -ExitCode 4 -Lines @(
            "[WARNING] System File Checker: $($SfcResult.Outcome).",
            "Step 1: Review the [SR] lines in $env:SystemRoot\Logs\CBS\CBS.log (the last 15 are in the session log).",
            "Step 2: Restart, run this script again, and if files still cannot be repaired use matching $($script:OsFamily) media or an in-place repair upgrade."
        )
    }
    Write-RtLog '[DONE] Repair run finished.'
    $script:RunResult = 'Completed'
    $global:TOOLKIT_EXIT_CODE = 0
}
# <<< MODULE modular/steps/11_sfc_finalize.cmd

# >>> MODULE modular/lib/entry.cmd
function Test-RtDependencies {
    # Shared dependency check (Toolkit-DependencyCheck). Stops with exit code 1 and an
    # Action line when this PC cannot run the repair. Administrator is required.
    $dep = Test-ToolkitDependencies -ToolName 'System Repair Toolkit' -MinimumBuild 10240 -Admin 'Required' `
        -Commands @('Get-CimInstance') -OptionalCommands @('Get-BitLockerVolume', 'Get-Service') `
        -Programs @('dism.exe', 'sfc.exe', 'reg.exe')
    Write-ToolkitDependencyReport -Result $dep
    if (-not $dep.Ok) {
        Show-RtNotice -ExitCode 1 -Lines @(
            '[STOPPED] This PC cannot run the repair. Follow the Action lines above.',
            'Nothing was changed.'
        )
    }
}

function Invoke-RtChecks {
    # Host entry: the read-only part of the run (dependency check and steps 1 to 3: pre-flight,
    # repair source, services/network/power/disk space) without DISM or SFC. Never ends the
    # process: a stop is returned as ExitCode and Result. The standalone script does not
    # use this function; it runs the same steps inline.
    $script:RtHosted   = $true
    $script:RtStopCode = $null
    $code = 0
    $result = 'Passed'
    $source = $null
    try {
        Test-RtDependencies
        Start-RtStage -Index 1 -Name 'Pre-flight checks'
        Test-RtAdminAndLaunchDir
        Get-RtInstalledOsInfo
        Test-RtRuntimeAndLocks
        Test-RtDiskAndReboot
        Complete-RtStage -Result 'Passed'
        Start-RtStage -Index 2 -Name 'Repair source'
        $source = Resolve-RtSource
        Complete-RtStage -Result $(if ($source.UseLocalMedia) { 'Local media' } else { 'Windows Update' })
        Start-RtStage -Index 3 -Name 'Services, network, power and disk space'
        Test-RtServicingServices -UseLocalMedia $source.UseLocalMedia
        Test-RtWsusAndInternet -UseLocalMedia $source.UseLocalMedia
        Test-RtPowerAndDisk
        Complete-RtStage -Result 'Passed'
    } catch {
        if ($script:RtStopCode -ne $null) {
            $code = [int]$script:RtStopCode
            $result = if ($code -eq 2) { 'Stopped' } else { 'Failed' }
        } else {
            $code = 1
            $result = 'Failed'
            Write-ToolkitError $_ 'Invoke-RtChecks'
        }
    } finally {
        $script:RtHosted = $false
    }
    return [pscustomobject]@{ Tool = 'Repair'; ExitCode = $code; Result = $result; Source = $source }
}
# <<< MODULE modular/lib/entry.cmd

# >>> MODULE modular/lib/handoff.cmd
function Get-RtForwardSwitchArgs {
    $flags = @('/NoWT')
    if ($env:TOOLKIT_FORCE_PS5 -eq '1')      { $flags += '/ForcePS5' }
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { $flags += '/NonInteractive' }
    if ($env:TOOLKIT_NO_LOG -eq '1')         { $flags += '/NoLog' }
    if ($env:TOOLKIT_ALLOW_SCROLL -eq '1')   { $flags += '/AllowScroll' }
    return (' ' + ($flags -join ' '))
}

function Invoke-RtPre25H2CompatHandoff {
    $cv = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
    $build = 0
    [void][int]::TryParse(("$(Get-ToolkitSafeProperty $cv 'CurrentBuild')" -replace '[^0-9]', ''), [ref]$build)
    if ($build -le 0 -or $build -ge 26200) { return }

    $compatScript = Join-Path $ScriptDir 'windows_repair_compat.cmd'
    if (Test-Path -LiteralPath $compatScript) {
        Write-Host "[Handoff] Build $build is older than Windows 11 25H2 (build 26200)."
        Write-Host '[Handoff] Starting windows_repair_compat.cmd, the edition for Windows 10 and Windows 11 24H2 and older...'
        Write-Host ''
        $proc = Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" `
            -ArgumentList ('/d /c call ' + [char]34 + $compatScript + [char]34 + (Get-RtForwardSwitchArgs)) `
            -WorkingDirectory "$env:SystemRoot\System32" -NoNewWindow -Wait -PassThru
        # The compat script already paused at its end; stop this launcher from pausing a second time.
        if (-not [string]::IsNullOrWhiteSpace($env:TOOLKIT_PAUSED_FLAG)) {
            try { [IO.File]::WriteAllText($env:TOOLKIT_PAUSED_FLAG, '1', [Text.Encoding]::ASCII) } catch {}
        }
        $global:TOOLKIT_EXIT_CODE = $proc.ExitCode
        exit $proc.ExitCode
    }

    Write-Host "[WARN] Build $build is older than Windows 11 25H2 (build 26200)." -ForegroundColor Yellow
    Write-Host '       This script is tested on 25H2 and newer. windows_repair_compat.cmd was not found next to it.' -ForegroundColor Yellow
    $ans = Read-RtTimedYesNo -Prompt 'Continue with this script anyway?' -Label 'Older build' -TimeoutSeconds 90 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] This PC runs build $build, which is older than Windows 11 25H2 (26200).",
            'Put windows_repair_compat.cmd in the same folder and run this script again, or run windows_repair_compat.cmd directly.'
        )
    }
}
# <<< MODULE modular/lib/handoff.cmd

# ----------------------------------------------------------------------------
# Session state
# ----------------------------------------------------------------------------
$ScriptPath = $env:SCRIPT_PATH
$ScriptDir  = if ($env:SCRIPT_DIR -match '^[A-Za-z]:\\?$') { $env:SCRIPT_DIR.Substring(0, 2) + '\' } else { "$env:SCRIPT_DIR".TrimEnd('\') }
Set-Location -LiteralPath "$env:SystemRoot\System32"
$env:PATH = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\Wbem;$env:SystemRoot\System32\WindowsPowerShell\v1.0"

$script:SessionLog      = $null
$script:UnsafeDir       = $false
$script:TempWim         = $null
$script:OsName          = ''
$script:OsEdition       = ''
$script:OsVersion       = ''
$script:OsBuild         = ''
$script:OsBuildInt      = 0
$script:OsUbr           = ''
$script:OsType          = ''
$script:OsFamily        = 'Windows'
$script:StageTotal      = 7
$script:StageIndex      = 0
$script:StageName       = ''
$script:StageStartUtc   = [DateTime]::UtcNow
$script:RunStartUtc     = [DateTime]::UtcNow
$script:StepResults     = New-Object System.Collections.Generic.List[object]
$script:RestartRequired = $false
$script:SummaryWritten  = $false
$script:RunResult       = 'Failed'
$script:Guards          = $null
# 64-bit dism.exe and sfc.exe are needed to service a 64-bit Windows. The launcher
# always starts 64-bit PowerShell; if this payload is ever hosted by a 32-bit
# process on 64-bit Windows, Sysnative reaches the real System32 (File System Redirector).
$script:SysDir          = "$env:SystemRoot\System32"
if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess -and (Test-Path -LiteralPath "$env:SystemRoot\Sysnative\dism.exe")) {
    $script:SysDir = "$env:SystemRoot\Sysnative"
}

# ----------------------------------------------------------------------------
# Wrapper mode: a script was dropped on this file. Run it with QuickEdit off
# and sleep blocked, then return its exit code. No repair steps run.
# ----------------------------------------------------------------------------
if (-not [string]::IsNullOrWhiteSpace($env:WRAP_TARGET)) {
    $script:Guards = Enter-ToolkitSessionGuards -AllowScroll $true -NonInteractive $true
    $wrapExit = 1
    try {
        $wrapExit = Invoke-RtWrapTarget -TargetPath $env:WRAP_TARGET -TargetArgs ([string]$env:WRAP_ARGS)
    } finally {
        Exit-ToolkitSessionGuards -NoReplay
    }
    $global:TOOLKIT_EXIT_CODE = [int]$wrapExit
    exit ([int]$wrapExit)
}

# Builds older than 25H2 (26200) hand off to windows_repair_compat.cmd before any console change.
Invoke-RtPre25H2CompatHandoff

# ----------------------------------------------------------------------------
# Repair run
# ----------------------------------------------------------------------------
$isInteractive = ($env:TOOLKIT_NONINTERACTIVE -ne '1')
$script:Guards = Enter-ToolkitSessionGuards -AllowScroll ($env:TOOLKIT_ALLOW_SCROLL -eq '1') -NonInteractive (-not $isInteractive)
Start-ToolkitActivity -Name $env:TOOL_TITLE -TotalSteps $script:StageTotal
try {
    Write-RtLog '============================================================================'
    Write-RtLog "  $($env:TOOL_NAME) v$($env:TOOL_VERSION)"
    Write-RtLog "  PowerShell $($PSVersionTable.PSVersion) ($($env:TOOLKIT_PS_ENGINE))   Started $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    Write-RtLog '  Steps: 1 pre-flight, 2 repair source, 3 services and space, 4 CheckHealth,'
    Write-RtLog '         5 ScanHealth, 6 RestoreHealth, 7 SFC. The status line and the window'
    Write-RtLog '         title show that the script is still working during long steps.'
    Write-RtLog '============================================================================'

    Test-RtDependencies

    Start-RtStage -Index 1 -Name 'Pre-flight checks'
    Test-RtAdminAndLaunchDir
    Get-RtInstalledOsInfo
    Test-RtRuntimeAndLocks
    Test-RtDiskAndReboot
    Complete-RtStage -Result 'Passed'

    Start-RtStage -Index 2 -Name 'Repair source'
    $source = Resolve-RtSource
    $sourceText = if ($source.UseLocalMedia) { "Local media ($($source.DismSourceArg))" } else { 'Windows Update' }
    Complete-RtStage -Result $sourceText

    Start-RtStage -Index 3 -Name 'Services, network, power and disk space'
    Test-RtServicingServices -UseLocalMedia $source.UseLocalMedia
    Test-RtWsusAndInternet -UseLocalMedia $source.UseLocalMedia
    Test-RtPowerAndDisk
    Complete-RtStage -Result 'Passed'

    $sfcResult  = $null
    $repairsRan = Invoke-RtHealthScan
    if ($repairsRan) {
        Invoke-RtRestoreHealth -UseLocalMedia $source.UseLocalMedia -DismSourceArg ([string]$source.DismSourceArg)
        $sfcResult = Invoke-RtSfcScan
    }
    Complete-RtRun -RepairsRan $repairsRan -SfcResult $sfcResult
} catch {
    $err = $_
    Show-RtNotice -ExitCode 1 -Lines @(
        "[ERROR] Unexpected error: $($err.Exception.Message)",
        "Where      : line $($err.InvocationInfo.ScriptLineNumber): $("$($err.InvocationInfo.Line)".Trim())",
        'The session log lists every step that ran before the error.'
    )
} finally {
    if ($null -eq $global:TOOLKIT_EXIT_CODE) {
        # Neither a notice nor the normal end set an exit code: Ctrl+C or a closed window stopped the run.
        $script:RunResult = 'Cancelled'
        $where = if ($script:StageIndex -gt 0) { "step $($script:StageIndex) of $($script:StageTotal) ($($script:StageName))" } else { 'start-up' }
        Clear-ToolkitActivityStatus
        Write-RtLog ''
        Write-RtLog "[STOPPED] The run was interrupted (Ctrl+C) during $where."
        Write-RtLog '          If DISM or SFC was running, wait until dism.exe and sfc.exe no longer show'
        Write-RtLog '          in Task Manager, then run this script again.'
        Write-RtSummary
    }
    Remove-RtTempWim
    Stop-ToolkitActivity -Result $script:RunResult
    if ($script:SessionLog) { Stop-ToolkitLog -ExitCode ([int]$(if ($null -ne $global:TOOLKIT_EXIT_CODE) { $global:TOOLKIT_EXIT_CODE } else { 1 })) }
    Exit-ToolkitSessionGuards
    $canWait = $false
    try { $canWait = $isInteractive -and [Environment]::UserInteractive -and -not [Console]::IsInputRedirected } catch { $canWait = $false }
    if ($canWait) { Wait-ToolkitExitKey -PausedFlagPath ([string]$env:TOOLKIT_PAUSED_FLAG) }
}
