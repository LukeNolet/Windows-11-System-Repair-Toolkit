@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: ============================================================================
:: Windows 10 and 11 System Repair Toolkit (Modular)
:: File    : modular\windows11_repair.cmd
:: Version : 2.0.0
:: Target  : Windows 10 and Windows 11, all builds (loads lib\*.cmd and steps\*.cmd)
:: Runtime : PowerShell 7.x auto-detect, Windows PowerShell 5.0/5.1 fallback (/ForcePS5)
:: Usage   : windows11_repair.cmd [switches] [script-to-wrap [args]]   (/? for help)
:: ============================================================================
:: ---- TOOL CONFIG (read by the shared launcher block below) ---------------
set "TOOL_NAME=Windows 10 and 11 System Repair Toolkit - Modular"
set "TOOL_VERSION=2.0.0"
set "TOOL_TITLE=Windows 10/11 System Repair Toolkit (Modular)"
set "TOOL_ADMIN_REASON=Administrator privileges are required to run DISM, SFC and CHKDSK repairs,"
set "TOOL_ADMIN_REASON2=query servicing state, and schedule a restart."
set "TOOL_UAC_DEFAULT=Y"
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
set "TOOLKIT_NON_INTERACTIVE=%TOOLKIT_NONINTERACTIVE%"
:: Drag-and-drop wrapper: first non-switch argument is a script to run with anti-pause
set "WRAP_TARGET=%TOOLKIT_POSITIONAL1%"
set "WRAP_ARGS=%TOOLKIT_POSITIONAL_REST%"
goto :eof

#===PS1_START===
if ($PSVersionTable.PSVersion.Major -lt 5) { Write-Host '[ERROR] PowerShell 5.0 or later (Windows 10/11) is required.'; exit 1 }
<#
.SYNOPSIS
    Windows 10 & Windows 11 System Repair Script - Fully Modular Orchestrator (PowerShell 5.0/5.1 & 7.x)
.DESCRIPTION
    Dot-sources 11 reusable lib\*.cmd utility modules and executes 11 granular steps\*.cmd
    modules inside one shared elevated PowerShell session across all Windows 10
    (1507-22H2 + LTSC) and Windows 11 (21H2-26H2+) versions. Supports WOW64 Sysnative
    redirection, PowerShell 7 auto-detection (/ForcePS5), CLI flags (/NonInteractive,
    /NoWT, /NoLog, /AllowScroll), and drag-and-drop anti-pause execution.
#>

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$ScriptPath = $env:SCRIPT_PATH
$ScriptDir  = if ($env:SCRIPT_DIR -match '^[A-Za-z]:\\?$') { $env:SCRIPT_DIR.Substring(0,2) + '\' } else { $env:SCRIPT_DIR.TrimEnd('\') }
Set-Location -LiteralPath "$env:SystemRoot\System32"
$env:PATH   = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\Wbem;$env:SystemRoot\System32\WindowsPowerShell\v1.0"

function Get-CmdModuleBlock {
    param([Parameter(Mandatory)][string]$RelativePath)
    $full = Join-Path $ScriptDir $RelativePath
    if (-not (Test-Path -LiteralPath $full)) {
        throw "Required module not found: $full"
    }
    $raw = [IO.File]::ReadAllText($full)
    $m   = '#===PS1_' + 'START==='
    $idx = $raw.IndexOf($m)
    if ($idx -lt 0) {
        throw "Invalid module (missing payload marker): $full"
    }
    return [ScriptBlock]::Create($raw.Substring($idx + $m.Length))
}

function Invoke-WrapTarget {
    param(
        [Parameter(Mandatory)][string]$TargetPath,
        [string]$TargetArgs = ''
    )
    if (-not (Test-Path -LiteralPath $TargetPath)) {
        Write-Host "[ERROR] Target script not found: $TargetPath"
        return 1
    }
    if ($TargetPath.Equals($ScriptPath, [StringComparison]::OrdinalIgnoreCase)) {
        Write-Host '[ERROR] Cannot wrap windows11_repair.cmd inside itself.'
        return 1
    }

    $wrapName = [IO.Path]::GetFileName($TargetPath)
    $wrapDir  = [IO.Path]::GetDirectoryName($TargetPath)
    if (-not $wrapDir) { $wrapDir = "$env:SystemRoot\System32" }
    $wrapExt  = [IO.Path]::GetExtension($TargetPath).ToLowerInvariant()
    $gTag     = if ($script:QuickEditDisabled) { 'Anti-Pause: ON' } else { 'Anti-Pause: OFF' }

    try { $Host.UI.RawUI.WindowTitle = "[RUNNING | $gTag] $wrapName" } catch {}
    Write-Host "[Anti-Pause] Session-only QuickEdit disabled ($gTag). Running: $TargetPath"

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
        $startParams.ArgumentList = ('/c call ' + [char]34 + $TargetPath + [char]34 + $TargetArgs)
    } else {
        $startParams.FilePath = $TargetPath
        $trimmedArgs = $TargetArgs.Trim()
        if ($trimmedArgs) { $startParams.ArgumentList = $trimmedArgs }
    }

    $proc = Start-Process @startParams
    return $proc.ExitCode
}

$libModules = @(
    'lib\logging.cmd',
    'lib\sleep_guard.cmd',
    'lib\quickedit_guard.cmd',
    'lib\terminal_host.cmd',
    'lib\progress_ui.cmd',
    'lib\temp_wim.cmd',
    'lib\timed_prompts.cmd',
    'lib\notice_dialog.cmd',
    'lib\dism_errors.cmd',
    'lib\dism_compat.cmd',
    'lib\reboot_bitlocker.cmd'
)

$stepModules = @(
    'steps\01_check_admin_dir.cmd',
    'steps\02_os_info.cmd',
    'steps\03_check_runtime_locks.cmd',
    'steps\04_check_disk_reboot.cmd',
    'steps\05_discover_media.cmd',
    'steps\06_check_services.cmd',
    'steps\07_check_wsus_ncsi.cmd',
    'steps\08_check_power_disk.cmd',
    'steps\09_dism_health_scan.cmd',
    'steps\10_dism_restore.cmd',
    'steps\11_sfc_finalize.cmd'
)

# Verify every required module exists before starting
foreach ($rel in ($libModules + $stepModules)) {
    $fullPath = Join-Path $ScriptDir $rel
    if (-not (Test-Path -LiteralPath $fullPath)) {
        Write-Host "[ERROR] Missing required module: $fullPath"
        Write-Host 'Extract the full modular folder (keeping lib\ and steps\ intact).'
        exit 1
    }
}

# Load all 11 reusable library modules into the shared session scope
foreach ($lib in $libModules) {
    . (Get-CmdModuleBlock -RelativePath $lib)
}

try {
    try { $script:OrigWindowTitle = $Host.UI.RawUI.WindowTitle } catch {}
    Disable-QuickEdit

    if ($env:WRAP_TARGET) {
        $wrapArgs = if ($env:WRAP_ARGS) { $env:WRAP_ARGS } else { '' }
        exit (Invoke-WrapTarget -TargetPath $env:WRAP_TARGET -TargetArgs $wrapArgs)
    }

    Invoke-TerminalSwitchPrompt -TargetScriptPath $ScriptPath -WindowTitle 'Windows 10/11 System Repair'
    Update-RepairProgress -Stage 'Tier 1: Pre-Flight Checks' -Operation 'Verifying Administrator privileges and launch security' -Percent 5

    Write-Host '============================================================================'
    Write-Host "  Windows 10 & Windows 11 System Repair Script (Modular | PS $($PSVersionTable.PSVersion))"
    Write-Host '============================================================================'
    Write-Host "[INFO] Script directory : $ScriptDir"
    Write-Host "[INFO] Working directory: $((Get-Location).Path) (locked to System32)"
    Write-Host ''

    foreach ($step in $stepModules) {
        . (Get-CmdModuleBlock -RelativePath $step)
    }
}
catch {
    $hres = $_.Exception.HResult
    Write-Log "[ERROR] Unhandled exception (HResult=$hres): $($_.Exception.Message)"
    $invCmd = Get-Prop $_.InvocationInfo 'MyCommand' ''
    if ($invCmd -and ("$invCmd" -like '*WindowsImage*' -or "$invCmd" -like '*Invoke-DismImageOp*')) {
        Invoke-DismFailure -Code $hres
    }
    Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
        "[ERROR] Unexpected error during repair: $($_.Exception.Message)",
        "HResult: $hres",
        "Logs: $env:SystemRoot\Logs\DISM\dism.log and $env:SystemRoot\Logs\CBS\CBS.log"
    )
}
finally {
    Clear-RepairProgress
    Restore-QuickEdit
    Disable-SleepGuard
    Remove-TempWim
}
