@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: ============================================================================
:: Windows 10 and 11 System Repair Toolkit (Compat, 24H2 and older)
:: File    : windows_repair_compat.cmd
:: Version : 2.0.0
:: Target  : Windows 10 (1507-22H2, LTSC) and Windows 11 up to 24H2 (Build < 26200)
:: Runtime : PowerShell 7.x auto-detect, Windows PowerShell 5.0/5.1 fallback (/ForcePS5)
:: Usage   : windows_repair_compat.cmd [switches] [script-to-wrap [args]]   (/? for help)
:: ============================================================================
:: ---- TOOL CONFIG (read by the shared launcher block below) ---------------
set "TOOL_NAME=Windows 10 and 11 System Repair Toolkit - Compat, 24H2 and older"
set "TOOL_VERSION=2.0.0"
set "TOOL_TITLE=Windows 10/11 System Repair Toolkit (Compat)"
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
    Windows 10 & Windows 11 (24H2 & Older, Builds 10240-26100) Compatibility Repair Script
.DESCRIPTION
    Dedicated standalone compatibility suite targeting Windows 10 (1507-22H2 + LTSB/LTSC
    2015-2021) and Windows 11 (21H2-24H2 + LTSC 2024) on x64, x86, and ARM64.
    Includes full compatibility fallback layers: DisplayVersion -> ReleaseId,
    CurrentBuild -> CurrentBuildNumber, .NET 4.6.0 Service StartType Registry/CIM fallback,
    DISM PowerShell module -> System32\dism.exe fallback, BitLocker -> Win32_EncryptableVolume
    CIM / manage-bde fallback, dual-endpoint NCSI (msftconnecttest.com -> msftncsi.com),
    shared enablement-package branches (18362-18363, 19041-19045, 22621-22631), dual-arch
    x64/x86 USB scanning, WOW64 Sysnative redirection, PS 7 auto-detection (/ForcePS5),
    Windows Terminal auto-launch (/NoWT), and CLI switches (/NonInteractive, /NoLog, /AllowScroll).
#>

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$ScriptPath = $env:SCRIPT_PATH
$ScriptDir  = if ($env:SCRIPT_DIR -match '^[A-Za-z]:\\?$') { $env:SCRIPT_DIR.Substring(0,2) + '\' } else { $env:SCRIPT_DIR.TrimEnd('\') }
Set-Location -LiteralPath "$env:SystemRoot\System32"
$env:PATH   = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\Wbem;$env:SystemRoot\System32\WindowsPowerShell\v1.0"

$script:SessionLog        = $null
$script:UnsafeDir         = $false
$script:TempWim           = $null
$script:SleepLocked       = $false
$script:QuickEditDisabled = $false
$script:OrigConsoleMode   = [uint32]0
$script:OrigWindowTitle   = $null
$script:ProgStage         = 'Initializing'
$script:ProgOp            = 'Starting...'
$script:ProgPct           = 0
$script:IsWindowsTerminal = [bool]$env:WT_SESSION
$script:NoScrollActive    = $false
$script:QuickEditReason   = ''
$script:DismModuleChecked = $false
$script:DismModuleReady   = $false
$script:OsName            = ''
$script:OsEdition         = ''
$script:OsVersion         = ''
$script:OsBuild           = ''
$script:OsBuildInt        = 0
$script:OsUbr             = ''
$script:OsType            = ''
$script:OsFamily          = 'Windows 10/11'

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class Win32SleepGuard {
    public const uint ES_CONTINUOUS      = 0x80000000;
    public const uint ES_SYSTEM_REQUIRED = 0x00000001;
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern uint SetThreadExecutionState(uint esFlags);
}
public static class Win32ConsoleGuard {
    public const int  STD_INPUT_HANDLE       = -10;
    public const uint ENABLE_QUICK_EDIT_MODE = 0x0040;
    public const uint ENABLE_EXTENDED_FLAGS  = 0x0080;
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr GetStdHandle(int nStdHandle);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool GetConsoleMode(IntPtr hConsoleHandle, out uint lpMode);
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool SetConsoleMode(IntPtr hConsoleHandle, uint dwMode);
    public static bool DisableQuickEdit(out uint origMode) {
        origMode = 0;
        IntPtr h = GetStdHandle(STD_INPUT_HANDLE);
        if (h == IntPtr.Zero || h == new IntPtr(-1)) return false;
        if (!GetConsoleMode(h, out origMode)) return false;
        uint newMode = (origMode & ~ENABLE_QUICK_EDIT_MODE) | ENABLE_EXTENDED_FLAGS;
        return SetConsoleMode(h, newMode);
    }
    public static bool RestoreConsoleMode(uint origMode) {
        IntPtr h = GetStdHandle(STD_INPUT_HANDLE);
        if (h == IntPtr.Zero || h == new IntPtr(-1)) return false;
        return SetConsoleMode(h, origMode | ENABLE_EXTENDED_FLAGS);
    }
}
"@ -ErrorAction SilentlyContinue

# ============================================================================
# CORE UTILITIES: LOGGING, GUARDS, TERMINAL HOST, PROMPTS & COMPAT ENGINES
# ============================================================================

function Write-Log {
    param([Parameter(Mandatory)][string]$Message)
    Write-Host $Message
    if ($script:SessionLog) {
        $ts = Get-Date -Format 'ddd MM/dd/yyyy HH:mm:ss.ff'
        Add-Content -LiteralPath $script:SessionLog -Value "[$ts] $Message" -Encoding UTF8 -ErrorAction SilentlyContinue
    }
}

function Write-LogOnly {
    param([Parameter(Mandatory)][string]$Message)
    if ($script:SessionLog) {
        $ts = Get-Date -Format 'ddd MM/dd/yyyy HH:mm:ss.ff'
        Add-Content -LiteralPath $script:SessionLog -Value "[$ts] $Message" -Encoding UTF8 -ErrorAction SilentlyContinue
    }
}

function Get-Prop {
    param($Obj, [string]$Name, $Default = '')
    if ($null -eq $Obj) { return $Default }
    $p = $Obj.PSObject.Properties[$Name]
    if ($null -ne $p -and $null -ne $p.Value) { return $p.Value }
    return $Default
}

function Test-IsReparsePoint {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        return (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)
    } catch { return $true }
}

function Get-ForwardSwitchArgs {
    param([switch]$IncludeNoWT)
    $flags = @()
    if ($env:TOOLKIT_FORCE_PS5 -eq '1')       { $flags += '/ForcePS5' }
    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') { $flags += '/NonInteractive' }
    if ($IncludeNoWT -and $env:TOOLKIT_SKIP_WT_PROMPT -eq '1') { $flags += '/NoWT' }
    if ($env:TOOLKIT_NO_LOG -eq '1')          { $flags += '/NoLog' }
    if ($env:TOOLKIT_ALLOW_SCROLL -eq '1')    { $flags += '/AllowScroll' }
    if ($flags.Count -eq 0) { return '' }
    return (' ' + ($flags -join ' '))
}

function Enable-SleepGuard {
    $langMode = $ExecutionContext.SessionState.LanguageMode
    if ($langMode -ne 'FullLanguage' -or -not ('Win32SleepGuard' -as [type])) {
        Write-Log "[Watchdog] [WARN] In-process sleep guard unavailable (LanguageMode=$langMode; WDAC/AppLocker/CLM may block Add-Type)."
        return
    }
    try {
        $prev = [Win32SleepGuard]::SetThreadExecutionState(
            [Win32SleepGuard]::ES_CONTINUOUS -bor [Win32SleepGuard]::ES_SYSTEM_REQUIRED
        )
        if ($prev -ne 0) {
            $script:SleepLocked = $true
            Write-Log '[Watchdog] In-process sleep guard enabled (SetThreadExecutionState ES_CONTINUOUS|ES_SYSTEM_REQUIRED).'
        } else {
            Write-Log '[Watchdog] [WARN] SetThreadExecutionState returned 0 (NULL); sleep guard was not armed.'
        }
    } catch {
        Write-Log "[Watchdog] [WARN] Could not enable sleep guard: $($_.Exception.Message)"
    }
}

function Disable-SleepGuard {
    if (-not $script:SleepLocked) { return }
    try {
        $prev = [Win32SleepGuard]::SetThreadExecutionState([Win32SleepGuard]::ES_CONTINUOUS)
        if ($prev -ne 0) {
            Write-Log '[Watchdog] Sleep guard released (SetThreadExecutionState ES_CONTINUOUS); normal sleep timers restored.'
        } else {
            Write-Log '[Watchdog] [WARN] SetThreadExecutionState returned 0 while releasing sleep guard.'
        }
    } catch {}
    $script:SleepLocked = $false
}

function Disable-QuickEdit {
    if ($script:QuickEditDisabled) { return }
    $langMode = $ExecutionContext.SessionState.LanguageMode
    if ($langMode -ne 'FullLanguage' -or -not ('Win32ConsoleGuard' -as [type])) {
        $script:QuickEditReason = "LanguageMode=$langMode (WDAC/AppLocker/CLM may block Add-Type)"
        return
    }
    try {
        [uint32]$orig = 0
        if ([Win32ConsoleGuard]::DisableQuickEdit([ref]$orig)) {
            $script:OrigConsoleMode   = $orig
            $script:QuickEditDisabled = $true
            $script:QuickEditReason   = ''
        } else {
            $script:QuickEditReason = 'SetConsoleMode returned false (non-interactive or redirected stdin)'
        }
    } catch {
        $script:QuickEditReason = $_.Exception.Message
    }
}

function Restore-QuickEdit {
    if (-not $script:QuickEditDisabled) { return }
    try {
        [void][Win32ConsoleGuard]::RestoreConsoleMode($script:OrigConsoleMode)
        if ($script:SessionLog) {
            Write-Log '[Console] QuickEdit Mode restored to original console state.'
        }
    } catch {}
    $script:QuickEditDisabled = $false
}

function Test-IsWindowsTerminal {
    return [bool]$env:WT_SESSION
}

function Find-WindowsTerminal {
    if ($env:LOCALAPPDATA) {
        $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\wt.exe'
        if (Test-Path -LiteralPath $alias) { return $alias }
    }
    $cmd = Get-Command 'wt.exe' -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Set-TaskbarProgress {
    param(
        [ValidateRange(0,4)][int]$State = 0,
        [ValidateRange(0,100)][int]$Percent = 0
    )
    if (-not $script:IsWindowsTerminal) { return }
    try {
        $esc = [char]27
        $bel = [char]7
        [Console]::Write("$esc]9;4;$State;$Percent$bel")
    } catch {}
}

function Enter-NoScrollBuffer {
    if ($env:TOOLKIT_ALLOW_SCROLL -eq '1') { return }
    if ($script:IsWindowsTerminal -and -not $script:NoScrollActive) {
        try {
            [Console]::Write("$([char]27)[?1049h")
            $script:NoScrollActive = $true
        } catch {}
    }
}

function Exit-NoScrollBuffer {
    if (-not $script:NoScrollActive) { return }
    try { [Console]::Write("$([char]27)[?1049l") } catch {}
    $script:NoScrollActive = $false
}

function Invoke-TerminalSwitchPrompt {
    param(
        [Parameter(Mandatory)][string]$TargetScriptPath,
        [string]$WindowTitle = 'Windows 10/11 Compat System Repair',
        [int]$TimeoutSeconds = 0
    )
    if (Test-IsWindowsTerminal) {
        $script:IsWindowsTerminal = $true
        return
    }
    if ($env:TOOLKIT_SKIP_WT_PROMPT -eq '1' -or $env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Host '[Console] Continuing in classic Console Host (/NoWT or /NonInteractive active).'
        return
    }
    $wtExe = Find-WindowsTerminal
    if (-not $wtExe) {
        Write-Host '[Console] Running in classic Console Host (conhost.exe); Windows Terminal not detected (CMD fallback active).'
        return
    }

    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    $isAdmin   = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $fwdArgs   = Get-ForwardSwitchArgs
    $q         = [char]34
    $wtArgs    = "-w new new-tab --title ${q}${WindowTitle}${q} ${q}$env:SystemRoot\System32\cmd.exe${q} /c call ${q}${TargetScriptPath}${q}${fwdArgs}"

    Write-Host '[Console] Windows Terminal detected; auto-launching inside Windows Terminal...'
    try {
        if ($isAdmin) {
            Start-Process -FilePath $wtExe -ArgumentList $wtArgs -Verb RunAs
        } else {
            Start-Process -FilePath $wtExe -ArgumentList $wtArgs
        }
        exit 0
    } catch {
        Write-Host "[Console] Could not auto-launch Windows Terminal ($($_.Exception.Message)); continuing in Console Host."
    }
}

function Update-RepairProgress {
    param(
        [Parameter(Mandatory)][string]$Stage,
        [Parameter(Mandatory)][string]$Operation,
        [ValidateRange(0,100)][int]$Percent,
        [int]$SecondsRemaining = -1,
        [switch]$Paused
    )
    if (-not $Paused) {
        $script:ProgStage = $Stage
        $script:ProgOp    = $Operation
        $script:ProgPct   = $Percent
    }
    $osTag    = if ($script:OsFamily) { $script:OsFamily } else { 'Windows 10/11' }
    $guardTag = if ($script:QuickEditDisabled) { 'Anti-Pause: ON' } else { 'Anti-Pause: OFF' }
    $activity = if ($Paused) { "$osTag System Repair [PAUSED | $guardTag]" } else { "$osTag System Repair [RUNNING | $guardTag]" }
    $status   = if ($Paused) { "PAUSED - $Stage ($Percent%)" } else { "$Stage ($Percent%)" }
    try {
        if ($SecondsRemaining -ge 0) {
            Write-Progress -Id 1 -Activity $activity -Status $status -CurrentOperation $Operation -PercentComplete $Percent -SecondsRemaining $SecondsRemaining
        } else {
            Write-Progress -Id 1 -Activity $activity -Status $status -CurrentOperation $Operation -PercentComplete $Percent
        }
    } catch {}
    try {
        if ($Paused) {
            $remTag = if ($SecondsRemaining -ge 0) { " (${SecondsRemaining}s)" } else { '' }
            $Host.UI.RawUI.WindowTitle = "[PAUSED$remTag] [$Percent%] $osTag System Repair - $Stage"
        } else {
            $Host.UI.RawUI.WindowTitle = "[$Percent%] $osTag System Repair - $Stage"
        }
    } catch {}
    Set-TaskbarProgress -State ($(if ($Paused) { 4 } else { 1 })) -Percent $Percent
}

function Clear-RepairProgress {
    $osTag = if ($script:OsFamily) { $script:OsFamily } else { 'Windows 10/11' }
    Set-TaskbarProgress -State 0 -Percent 0
    Exit-NoScrollBuffer
    try { Write-Progress -Id 1 -Activity "$osTag System Repair" -Completed } catch {}
    if ($null -ne $script:OrigWindowTitle) {
        try { $Host.UI.RawUI.WindowTitle = $script:OrigWindowTitle } catch {}
    }
}

function Remove-TempWim {
    if (-not ($script:TempWim -and (Test-Path -LiteralPath $script:TempWim))) { return }
    Remove-Item -LiteralPath $script:TempWim -Force -ErrorAction SilentlyContinue
    Write-Log "[Cleanup] Removed temporary exported WIM: $($script:TempWim)"
    $script:TempWim = $null
}

function Clear-ConsoleKeyBuffer {
    try {
        while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
    } catch {}
}

function Read-TimedYesNo {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [Parameter(Mandatory)][string]$Label,
        [int]$TimeoutSeconds = 90,
        [ValidateSet('Y','N')][string]$Default = 'N'
    )
    Write-Log "  [Prompt] $Label (${TimeoutSeconds}s, default $Default)..."
    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Log "  [Choice] $Label result: $Default (/NonInteractive)"
        return $Default
    }

    Clear-ConsoleKeyBuffer
    Write-Host "$Prompt [Y/N] (Defaults to $Default in ${TimeoutSeconds}s): " -NoNewline
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $result   = $null
    $lastSec  = -1
    try {
        while ((Get-Date) -lt $deadline) {
            $rem = [int][Math]::Ceiling(($deadline - (Get-Date)).TotalSeconds)
            if ($rem -ne $lastSec) {
                $lastSec = $rem
                Update-RepairProgress -Stage "Waiting for Input: $Label" -Operation "Press Y or N (defaults to $Default in ${rem}s; Esc cancels)" -Percent $script:ProgPct -SecondsRemaining $rem -Paused
            }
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
        Write-Host "$Default (non-interactive fallback)"
        $result = $Default
    } finally {
        Update-RepairProgress -Stage $script:ProgStage -Operation $script:ProgOp -Percent $script:ProgPct
    }
    Write-Log "  [Choice] $Label result: $result"
    return $result
}

function Wait-SkippableSeconds {
    param(
        [int]$Seconds = 30,
        [Parameter(Mandatory)][string]$NextStepLabel
    )
    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Log "[Wait] Non-interactive mode (/NonInteractive); skipping ${Seconds}s wait before $NextStepLabel."
        return
    }

    Clear-ConsoleKeyBuffer
    Write-Log "[Wait] Waiting $Seconds seconds before $NextStepLabel (press Enter or any key to proceed now)..."
    $deadline = (Get-Date).AddSeconds($Seconds)
    $lastSec  = -1
    try {
        while ((Get-Date) -lt $deadline) {
            if ([Console]::KeyAvailable) {
                [void][Console]::ReadKey($true)
                Write-Host ''
                Write-Log "[Wait] Key pressed; proceeding immediately to $NextStepLabel."
                return
            }
            $rem = [int][Math]::Ceiling(($deadline - (Get-Date)).TotalSeconds)
            if ($rem -ne $lastSec) {
                $lastSec = $rem
                Update-RepairProgress -Stage "Waiting before $NextStepLabel" -Operation "Auto-continuing in ${rem}s (press Enter or any key to skip)" -Percent $script:ProgPct -SecondsRemaining $rem -Paused
                Write-Host "`r[PAUSED ${rem}s] Waiting before $NextStepLabel (press Enter to proceed now)...   " -NoNewline
            }
            Start-Sleep -Milliseconds 150
        }
        Write-Host ''
    } catch {
        Start-Sleep -Seconds $Seconds
    }
    Write-Log "[Wait] Resuming for $NextStepLabel."
}

function Read-TimedIndex {
    param(
        [Parameter(Mandatory)][string]$Prompt,
        [Parameter(Mandatory)][string]$Label,
        [Parameter(Mandatory)][int[]]$ValidIndices,
        [Parameter(Mandatory)][int]$DefaultIndex,
        [int]$TimeoutSeconds = 90
    )
    $validList = ($ValidIndices -join ', ')
    Write-Log "  [Prompt] $Label (Valid: $validList; ${TimeoutSeconds}s, default $DefaultIndex)..."
    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Log "  [Choice] $Label result: $DefaultIndex (/NonInteractive)"
        return $DefaultIndex
    }

    Clear-ConsoleKeyBuffer
    Write-Host "$Prompt [Valid: $validList] (Defaults to $DefaultIndex in ${TimeoutSeconds}s): " -NoNewline
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $buf      = ''
    $result   = $null
    $lastSec  = -1
    try {
        while ((Get-Date) -lt $deadline) {
            $rem = [int][Math]::Ceiling(($deadline - (Get-Date)).TotalSeconds)
            if ($rem -ne $lastSec) {
                $lastSec = $rem
                Update-RepairProgress -Stage "Waiting for Input: $Label" -Operation "Enter index ($validList) + Enter (defaults to $DefaultIndex in ${rem}s; Esc cancels)" -Percent $script:ProgPct -SecondsRemaining $rem -Paused
            }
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
        Write-Host "$DefaultIndex (non-interactive fallback)"
        $result = $DefaultIndex
    } finally {
        Update-RepairProgress -Stage $script:ProgStage -Operation $script:ProgOp -Percent $script:ProgPct
    }
    Write-Log "  [Choice] $Label result: $result"
    return $result
}

function Initialize-SessionLog {
    if ($env:TOOLKIT_NO_LOG -eq '1') {
        $script:SessionLog = $null
        Write-Host '[INFO] Session file logging disabled (/NoLog).'
        return
    }

    $ts       = Get-Date -Format 'yyyyMMdd_HHmmss'
    $logName  = "dism_repair_$($env:COMPUTERNAME)_$ts.log"
    $primary  = Join-Path $ScriptDir $logName
    $fallback = Join-Path "$env:SystemRoot\Logs" $logName
    $target   = if ($script:UnsafeDir -or (Test-IsReparsePoint $primary)) { $fallback } else { $primary }

    $header = @(
        '============================================================================',
        "  WINDOWS 10/11 COMPAT SYSTEM REPAIR SESSION LOG [$(Get-Date -Format 'ddd MM/dd/yyyy HH:mm:ss.ff')]",
        '============================================================================',
        "Script Dir : $ScriptDir",
        "Work Dir   : $((Get-Location).Path)",
        "Unsafe Dir : $($script:UnsafeDir)",
        "PS Version : $($PSVersionTable.PSVersion)",
        '============================================================================'
    )

    try {
        Set-Content -LiteralPath $target -Value $header -Encoding UTF8 -ErrorAction Stop
        $script:SessionLog = $target
    } catch {
        try {
            Set-Content -LiteralPath $fallback -Value $header -Encoding UTF8 -ErrorAction Stop
            $script:SessionLog = $fallback
        } catch {
            $script:SessionLog = $null
        }
    }
    if ($script:SessionLog) {
        Write-Host "[INFO] Session log initialized: $($script:SessionLog)"
    }
}

function Show-RepairNotice {
    param(
        [Parameter(Mandatory)][string[]]$Lines,
        [int]$ExitCode = 1,
        [switch]$IsElevated
    )
    Clear-RepairProgress
    Restore-QuickEdit
    Disable-SleepGuard
    Remove-TempWim

    $noticePrimary  = Join-Path $ScriptDir 'dism_repair_notice.log'
    $noticeFallback = Join-Path "$env:SystemRoot\Logs" 'dism_repair_notice.log'
    $noticePath     = $noticePrimary
    if ($script:UnsafeDir -or ($noticePath -match '[&%^()!|<>"]') -or (Test-IsReparsePoint $noticePath)) {
        $noticePath = $noticeFallback
    }

    $body = @(
        '============================================================================',
        "  SYSTEM REPAIR SCRIPT NOTICE  [$(Get-Date -Format 'ddd MM/dd/yyyy HH:mm:ss.ff')]",
        '============================================================================',
        ''
    ) + $Lines + @(
        '',
        '============================================================================'
    )

    try {
        Set-Content -LiteralPath $noticePath -Value $body -Encoding UTF8 -ErrorAction Stop
    } catch {
        $noticePath = $noticeFallback
        Set-Content -LiteralPath $noticePath -Value $body -Encoding UTF8 -ErrorAction SilentlyContinue
    }

    if ($script:SessionLog) {
        Write-LogOnly '--- NOTICE / STOP ---'
        foreach ($l in $Lines) { Write-LogOnly $l }
        Write-LogOnly "Notice log: $noticePath"
    }

    $sLogDisp = if ($script:SessionLog) { $script:SessionLog } else { '(not started yet)' }

    if ($env:TOOLKIT_NON_INTERACTIVE -eq '1') {
        Write-Host ''
        $body | ForEach-Object { Write-Host $_ }
        Write-Host "Notice log : $noticePath"
        Write-Host "Session log: $sLogDisp"
        if ($IsElevated) { [Environment]::Exit($ExitCode) } else { exit $ExitCode }
    }

    $nPathCmd = ($noticePath -replace '[&%^()!|<>"]', '_')
    $sLogCmd  = ($sLogDisp   -replace '[&%^()!|<>"]', '_')
    $cmdLine  = "cmd.exe /c title System Repair Notice & type `"$nPathCmd`" & echo. & echo Notice log: `"$nPathCmd`" & echo Session log: `"$sLogCmd`" & echo. & pause"
    $runas    = Start-Process -FilePath "$env:SystemRoot\System32\runas.exe" -ArgumentList "/trustlevel:0x20000 `"$($cmdLine.Replace('"','\"'))`"" -NoNewWindow -PassThru -Wait -ErrorAction SilentlyContinue

    if (-not $runas -or $runas.ExitCode -ne 0) {
        $openedNonElev = $false
        try {
            Start-Process -FilePath "$env:SystemRoot\explorer.exe" -ArgumentList "`"$noticePath`"" -ErrorAction Stop
            $openedNonElev = $true
        } catch {}
        Write-Host ''
        $body | ForEach-Object { Write-Host $_ }
        Write-Host "Notice log : $noticePath"
        Write-Host "Session log: $sLogDisp"
        if ($openedNonElev) {
            Write-Host '[INFO] Opened notice log in non-elevated viewer (explorer.exe fallback); closing admin console in 5 seconds...'
            Start-Sleep -Seconds 5
        } else {
            Write-Host '[WARN] Could not launch non-elevated notice window; closing in 15 seconds...'
            Start-Sleep -Seconds 15
        }
    }

    if ($IsElevated) { [Environment]::Exit($ExitCode) } else { exit $ExitCode }
}

function Invoke-DismFailure {
    param([int]$Code)
    Write-Log "[ERROR] DISM failed with exit code $Code. Extracting last 20 lines of dism.log..."
    $dismLog = "$env:SystemRoot\Logs\DISM\dism.log"
    if (Test-Path -LiteralPath $dismLog) {
        Get-Content -LiteralPath $dismLog -Tail 20 -ErrorAction SilentlyContinue | ForEach-Object {
            Write-LogOnly "  [dism.log] $_"
        }
    }

    $osLabel = if ($script:OsFamily) { $script:OsFamily } else { 'Windows 10/11' }
    $recStep = if ($script:OsBuildInt -ge 22621) {
        'If persistent, use Settings -> System -> Recovery -> Fix problems using Windows Update (Win 11 22H2+) or an in-place repair upgrade.'
    } else {
        "If persistent, perform an in-place repair upgrade using matching $osLabel ISO media (keeps files and apps)."
    }

    $map = @{
        '-2146498529' = @('0x800f081f / CBS_E_SOURCE_MISSING', 'DISM could not locate clean replacement source files (WSUS or mismatched media build).', "Attach matching $osLabel USB/ISO media for your exact OS edition/build and re-run.", 'Check Group Policy for optional component installation / WSUS settings.')
        '-2146498298' = @('0x800f0906 / CBS_E_DOWNLOAD_FAILURE', 'Unable to download repair payload from Windows Update (firewall, proxy, or offline).', "Check internet/proxy/firewall access, or attach matching $osLabel USB/ISO media.", 'Re-run in Local media mode (/LimitAccess) to repair completely offline.')
        '-2146498297' = @('0x800f0907 / CBS_E_GROUPPOLICY_DISALLOWED', 'Group Policy blocked DISM from downloading repair files from Windows Update.', "Attach matching $osLabel USB/ISO media and re-run in Local mode.", 'Inspect HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU (UseWUServer).')
        '-2146498220' = @('0x800f0954 / WSUS_REPAIR_SOURCE_BLOCKED', 'WSUS (UseWUServer=1) is active and lacks optional component / image repair payload files.', "Attach matching $osLabel USB/ISO media and re-run in Local mode (/LimitAccess).", 'Or enable Group Policy "Specify settings for optional component installation and component repair" (RepairContentServerSource=2).')
        '-2146498283' = @('0x800f0915 / CBS_E_REPAIR_FAILED', 'DISM could not locate valid repair content for severe component store corruption.', "Attach matching $osLabel USB/ISO media (same build/patch level) and re-run.", $recStep)
        '-2146498270' = @('0x800f0922 / CBS_E_INSTALLERS_FAILED', 'Advanced installer or servicing transaction failed (low EFI space or VPN/AV block).', 'Verify free space on the EFI/System Reserved partition and pause third-party AV/VPN.', 'Inspect %SystemRoot%\Logs\CBS\CBS.log for the failing installer or package.')
        '-2146498511' = @('0x800f0831 / CBS_E_STORE_CORRUPTION', 'Component store is missing a manifest or prerequisite update package.', 'Search CBS.log for 0x800f0831 to identify the missing KB package.', 'Install the missing KB from Microsoft Update Catalog or run an in-place repair upgrade.')
        '-2147010815' = @('0x80073701 / ERROR_SXS_ASSEMBLY_MISSING', 'Referenced WinSxS assembly is missing from the component store.', 'Search CBS.log for SXS_ASSEMBLY_MISSING to identify the missing component.', "Retry with matching $osLabel USB/ISO media or perform an in-place repair upgrade.")
        '14081'       = @('0x80073701 / ERROR_SXS_ASSEMBLY_MISSING', 'Referenced WinSxS assembly is missing from the component store.', 'Search CBS.log for SXS_ASSEMBLY_MISSING to identify the missing component.', "Retry with matching $osLabel USB/ISO media or perform an in-place repair upgrade.")
        '-2147010798' = @('0x80073712 / ERROR_SXS_COMPONENT_STORE_CORRUPT', 'WinSxS component store metadata is damaged.', 'Run DISM /Online /Cleanup-Image /StartComponentCleanup, then retry with matching media.', 'If corruption remains, perform an in-place repair upgrade (keeps files and apps).')
        '14098'       = @('0x80073712 / ERROR_SXS_COMPONENT_STORE_CORRUPT', 'WinSxS component store metadata is damaged.', 'Run DISM /Online /Cleanup-Image /StartComponentCleanup, then retry with matching media.', 'If corruption remains, perform an in-place repair upgrade (keeps files and apps).')
        '1726'        = @('0x800706be / RPC_S_CALL_FAILED', 'RPC call to TrustedInstaller failed (service crash or EDR/AV interference).', 'Check Event Logs for TrustedInstaller crashes and test EDR/AV exclusions.', 'Reboot the PC and retry DISM /RestoreHealth.')
        '-2147023170' = @('0x800706be / RPC_S_CALL_FAILED', 'RPC call to TrustedInstaller failed (service crash or EDR/AV interference).', 'Check Event Logs for TrustedInstaller crashes and test EDR/AV exclusions.', 'Reboot the PC and retry DISM /RestoreHealth.')
        '112'         = @('0x80070070 / ERROR_DISK_FULL', "Insufficient free disk space on $env:SystemDrive to stage repair files.", "Free 5-10 GB on $env:SystemDrive and run DISM /StartComponentCleanup.", 'Re-run this repair script after freeing disk space.')
        '-2147024784' = @('0x80070070 / ERROR_DISK_FULL', "Insufficient free disk space on $env:SystemDrive to stage repair files.", "Free 5-10 GB on $env:SystemDrive and run DISM /StartComponentCleanup.", 'Re-run this repair script after freeing disk space.')
        '1392'        = @('0x570 / ERROR_FILE_CORRUPT', 'File or directory on disk is corrupted and unreadable.', "Run chkdsk $env:SystemDrive /f and reboot to repair NTFS corruption first.", 'After chkdsk completes cleanly, re-run this repair script.')
        '50'          = @('0x32 / ERROR_NOT_SUPPORTED', 'DISM /Online is not supported in WinPE or when MiniNT registry key exists.', "Boot into normal $osLabel, or use offline DISM /Image:C:\ in WinPE.", 'Inspect HKLM\SYSTEM\CurrentControlSet\Control\MiniNT.')
        '87'          = @('0x57 / ERROR_INVALID_PARAMETER', 'Invalid DISM command-line option or malformed /Source path.', 'Verify the USB/ISO media path and index (Get-WindowsImage / dism /Get-WimInfo) and check dism.log.', 'Confirm you are running native architecture PowerShell / System32\dism.exe.')
        '5'           = @('0x80070005 / E_ACCESSDENIED', 'Access denied to system files, CBS store, or USB/ISO media source.', 'Verify Administrator elevation, Read permissions on media, and AV/EDR tamper protection.', 'Inspect %SystemRoot%\Logs\DISM\dism.log for the blocked path.')
        '-2147024891' = @('0x80070005 / E_ACCESSDENIED', 'Access denied to system files, CBS store, or USB/ISO media source.', 'Verify Administrator elevation, Read permissions on media, and AV/EDR tamper protection.', 'Inspect %SystemRoot%\Logs\DISM\dism.log for the blocked path.')
    }

    $key = "$Code"
    if ($map.ContainsKey($key)) {
        $info = $map[$key]
        Show-RepairNotice -IsElevated -ExitCode $Code -Lines @(
            "[ERROR] DISM failed with Code $Code ($($info[0])).",
            "Cause: $($info[1])",
            "Next Step 1: $($info[2])",
            "Next Step 2: $($info[3])",
            "Logs: $env:SystemRoot\Logs\DISM\dism.log and $env:SystemRoot\Logs\CBS\CBS.log"
        )
    }
    Show-RepairNotice -IsElevated -ExitCode $Code -Lines @(
        "[ERROR] DISM failed with Code $Code.",
        'Cause: Unmapped DISM/CBS error code.',
        "Next Step 1: Inspect $env:SystemRoot\Logs\DISM\dism.log and $env:SystemRoot\Logs\CBS\CBS.log.",
        "Next Step 2: Attach matching $osLabel USB/ISO media and re-run, or perform an in-place repair upgrade."
    )
}

function Test-DismModuleReady {
    if ($script:DismModuleChecked) { return $script:DismModuleReady }
    $script:DismModuleChecked = $true
    try {
        if (-not (Get-Module -Name 'Dism' -ErrorAction SilentlyContinue)) {
            Import-Module -Name 'Dism' -ErrorAction Stop | Out-Null
        }
        $hasRepair = [bool](Get-Command -Name 'Repair-WindowsImage' -ErrorAction SilentlyContinue)
        $hasGet    = [bool](Get-Command -Name 'Get-WindowsImage' -ErrorAction SilentlyContinue)
        $script:DismModuleReady = ($hasRepair -and $hasGet)
    } catch {
        $script:DismModuleReady = $false
    }
    return $script:DismModuleReady
}

function Invoke-DismImageOp {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('CheckHealth','ScanHealth','RestoreHealth','StartComponentCleanup')]
        [string]$Operation
    )

    if (Test-DismModuleReady) {
        try {
            $params = @{ Online = $true }
            $params[$Operation] = $true
            $res = Repair-WindowsImage @params
            return [PSCustomObject]@{
                ImageHealthState = "$(Get-Prop $res 'ImageHealthState' 'Healthy')"
                RestartNeeded    = [bool](Get-Prop $res 'RestartNeeded' $false)
                Engine           = 'Repair-WindowsImage'
            }
        } catch [System.Management.Automation.CommandNotFoundException] {
            $script:DismModuleReady = $false
            Write-Log "  [Compat] Dism PowerShell module unavailable; falling back to native System32\dism.exe /$Operation."
        }
    } else {
        Write-Log "  [Compat] Repair-WindowsImage cmdlet unavailable; falling back to native System32\dism.exe /$Operation."
    }

    $dismExe = "$env:SystemRoot\System32\dism.exe"
    $arg     = "/$Operation"
    Write-Log "  [Running] dism.exe /Online /Cleanup-Image $arg"
    $lines = @()
    & $dismExe /Online /Cleanup-Image $arg 2>&1 | ForEach-Object {
        $line = "$_"
        $lines += $line
        Write-Host $line
        Write-LogOnly "  [dism.exe] $line"
    }
    $rc = $LASTEXITCODE
    if ($rc -ne 0 -and $rc -ne 3010) {
        Invoke-DismFailure -Code $rc
    }

    $health = 'Healthy'
    if ($Operation -eq 'CheckHealth' -or $Operation -eq 'ScanHealth') {
        $joined = ($lines -join "`n")
        if ($joined -match 'No component store corruption detected|The component store is healthy') {
            $health = 'Healthy'
        } elseif ($joined -match 'non-repairable') {
            $health = 'NonRepairable'
        } else {
            $health = 'Repairable'
        }
    }

    return [PSCustomObject]@{
        ImageHealthState = $health
        RestartNeeded    = ($rc -eq 3010)
        Engine           = 'dism.exe'
    }
}

function Get-WindowsImageCompat {
    param(
        [Parameter(Mandatory)][string]$ImagePath,
        [int]$Index = 0
    )

    if (Test-DismModuleReady) {
        try {
            if ($Index -gt 0) {
                return Get-WindowsImage -ImagePath $ImagePath -Index $Index
            }
            return @(Get-WindowsImage -ImagePath $ImagePath)
        } catch [System.Management.Automation.CommandNotFoundException] {
            $script:DismModuleReady = $false
            Write-Log '  [Compat] Get-WindowsImage unavailable; falling back to native System32\dism.exe /Get-WimInfo.'
        }
    } else {
        Write-Log '  [Compat] Get-WindowsImage cmdlet unavailable; falling back to native System32\dism.exe /Get-WimInfo.'
    }

    $dismExe = "$env:SystemRoot\System32\dism.exe"
    if ($Index -gt 0) {
        $out = & $dismExe /English /Get-WimInfo "/WimFile:$ImagePath" "/Index:$Index" 2>&1
        if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
        $name = ''; $ver = ''; $spb = 'N/A'
        foreach ($ln in $out) {
            $s = "$ln"
            if ($s -match '^\s*Name\s*:\s*(.+)$') { $name = $Matches[1].Trim() }
            elseif ($s -match '^\s*Version\s*:\s*(.+)$') { $ver = $Matches[1].Trim() }
            elseif ($s -match '^\s*ServicePack Build\s*:\s*(.+)$') { $spb = $Matches[1].Trim() }
        }
        return [PSCustomObject]@{ ImageIndex = $Index; ImageName = $name; Version = $ver; SPBuild = $spb }
    }

    $out = & $dismExe /English /Get-WimInfo "/WimFile:$ImagePath" 2>&1
    if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
    $list = @()
    $curIdx = 0
    foreach ($ln in $out) {
        $s = "$ln"
        if ($s -match '^\s*Index\s*:\s*(\d+)$') {
            $curIdx = [int]$Matches[1]
        } elseif ($s -match '^\s*Name\s*:\s*(.+)$' -and $curIdx -gt 0) {
            $list += [PSCustomObject]@{ ImageIndex = $curIdx; ImageName = $Matches[1].Trim() }
            $curIdx = 0
        }
    }
    return $list
}

function Get-ServiceStartTypeCompat {
    param($ServiceObj, [Parameter(Mandatory)][string]$ServiceName)
    $st = Get-Prop $ServiceObj 'StartType' ''
    if ("$st" -ne '') { return "$st" }
    # Fallback for Windows 10 1507 / .NET Framework 4.6.0 (ServiceController.StartType added in .NET 4.6.1)
    $regSvc   = Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Services\$ServiceName" -Name 'Start' -ErrorAction SilentlyContinue
    $startVal = Get-Prop $regSvc 'Start' $null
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
    $cimMode = "$(Get-Prop $cimSvc 'StartMode' '')"
    if ($cimMode) { return $cimMode }
    return 'Missing'
}

function Test-BitLockerPreBootPin {
    $bdeOut = @()
    if (Test-Path -LiteralPath "$env:SystemRoot\System32\manage-bde.exe") {
        $bdeOut = @(& "$env:SystemRoot\System32\manage-bde.exe" -status $env:SystemDrive 2>$null)
        foreach ($bLine in $bdeOut) { Write-LogOnly "  [BitLocker] $bLine" }
    }

    try {
        if (Get-Command -Name 'Get-BitLockerVolume' -ErrorAction SilentlyContinue) {
            $blv = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop
            $pinTypes = @('TpmPin','TpmStartupKey','TpmPinStartupKey','ExternalKey')
            $hasPin = [bool]($blv -and $blv.ProtectionStatus -eq 'On' -and ($blv.KeyProtector | Where-Object { $pinTypes -contains $_.KeyProtectorType }))
            return [PSCustomObject]@{ PinDetected = $hasPin; CheckedVia = 'Get-BitLockerVolume' }
        }
    } catch {}

    # Compatibility fallback for Windows 10/11 Home (Device Encryption) & SKUs without BitLocker PS module
    try {
        $encVol = Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' `
            -ClassName 'Win32_EncryptableVolume' -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction SilentlyContinue
        if ($encVol) {
            $hasPin = $false
            if ((Get-Prop $encVol 'ProtectionStatus' 0) -eq 1) {
                $kpRes = Invoke-CimMethod -InputObject $encVol -MethodName 'GetKeyProtectors' -Arguments @{ KeyProtectorType = [uint32]0 } -ErrorAction SilentlyContinue
                $kpIds = @(Get-Prop $kpRes 'VolumeKeyProtectorID' @())
                foreach ($kpId in $kpIds) {
                    $tRes = Invoke-CimMethod -InputObject $encVol -MethodName 'GetKeyProtectorType' -Arguments @{ VolumeKeyProtectorID = "$kpId" } -ErrorAction SilentlyContinue
                    if ((Get-Prop $tRes 'KeyProtectorType' -1) -in @(2,4,5,6)) { $hasPin = $true; break }
                }
            }
            return [PSCustomObject]@{ PinDetected = $hasPin; CheckedVia = 'Win32_EncryptableVolume (CIM)' }
        }
    } catch {}

    if ($bdeOut.Count -gt 0) {
        $bdeJoined = ($bdeOut -join "`n")
        $hasPin = ($bdeJoined -match 'Protection\s+On' -and $bdeJoined -match 'TPM And PIN|TPM And Startup Key|External Key')
        return [PSCustomObject]@{ PinDetected = $hasPin; CheckedVia = 'manage-bde.exe' }
    }

    return [PSCustomObject]@{ PinDetected = $false; CheckedVia = '' }
}

function Invoke-ScheduledReboot {
    Clear-RepairProgress
    Restore-QuickEdit
    Disable-SleepGuard
    Remove-TempWim

    Write-Log "[Check] Checking BitLocker / Device Encryption pre-boot unlock status on $env:SystemDrive..."
    $bl = Test-BitLockerPreBootPin
    if ($bl.PinDetected) {
        Write-Log "[WARN] BitLocker pre-boot PIN or Startup Key detected on $env:SystemDrive (via $($bl.CheckedVia))."
        Write-Host '[WARN] BitLocker PIN/Key is enabled: this PC will wait for manual unlock at reboot.'
    } elseif ($bl.CheckedVia) {
        Write-Log "  [BitLocker] Pre-boot unlock check: OK (via $($bl.CheckedVia))"
    } else {
        Write-Log '  [BitLocker] BitLocker/Device Encryption provider unavailable or drive unprotected.'
    }

    Write-Log '[Running] shutdown.exe /r /t 120 /d p:2:2'
    & "$env:SystemRoot\System32\shutdown.exe" /r /t 120 /d p:2:2 /c "Windows repair script requires a restart. Save all open work immediately."
    $rc = $LASTEXITCODE
    if ($rc -ne 0) {
        Write-Log "[ERROR] shutdown.exe failed with code $rc."
        Show-RepairNotice -IsElevated -ExitCode $rc -Lines @(
            "[ERROR] Could not schedule automatic restart (Code: $rc).",
            'Please restart your PC manually to complete repairs.'
        )
    }

    Write-Host ''
    Write-Log 'Restart scheduled in 2 minutes (open applications will be closed automatically).'
    Write-Log 'To abort the restart, press Win+R or open Command Prompt and run: shutdown /a'
    if ($script:SessionLog) { Write-Log "[INFO] Full session log saved to: $($script:SessionLog)" }
    if ($env:TOOLKIT_NON_INTERACTIVE -ne '1') {
        Write-Host ''
        Write-Host 'This window will remain open for 90 seconds before closing...'
        Start-Sleep -Seconds 90
    }
    [Environment]::Exit(0)
}

# ============================================================================
# FLAT STAGE FUNCTIONS (TIER 1 - TIER 4 & REPAIR PIPELINE)
# ============================================================================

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
        Write-Host '[ERROR] Cannot wrap windows_repair_compat.cmd inside itself.'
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

function Test-AdminAndLaunchDir {
    Write-Host '[Check 1/11] Checking Administrator privileges (WindowsPrincipal)...'
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    $isAdmin   = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Host '  [FAIL] Not running with Administrator privileges.'
        $ans = Read-TimedYesNo -Prompt 'Attempt to relaunch this script as Administrator via UAC?' -Label 'UAC Elevation' -TimeoutSeconds 90 -Default 'N'
        if ($ans -eq 'Y') {
            Write-Host "  [Running] Elevating `"$ScriptPath`" via Start-Process -Verb RunAs..."
            try {
                $fwdArgs = Get-ForwardSwitchArgs -IncludeNoWT
                Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" `
                    -ArgumentList ('/c call ' + [char]34 + $ScriptPath + [char]34 + $fwdArgs) `
                    -WorkingDirectory "$env:SystemRoot\System32" -Verb RunAs
                Write-Host '  [PASS] Elevated terminal launched. Closing this non-elevated window...'
                exit 0
            } catch {
                Show-RepairNotice -ExitCode 1 -Lines @(
                    '[ERROR] UAC elevation was cancelled or blocked.',
                    "Right-click the script and select 'Run as administrator'."
                )
            }
        }
        Show-RepairNotice -ExitCode 1 -Lines @(
            '[ERROR] This script must be run as Administrator.',
            "Right-click the script and select 'Run as administrator'."
        )
    }
    Write-Host '  [PASS] Administrator privileges confirmed.'

    Write-Host '[Check 1b/11] Checking launch directory security...'
    $unsafePrefixes = @($env:USERPROFILE, $env:PUBLIC, $env:TEMP, "$env:SystemRoot\Temp") | Where-Object { $_ }
    $normDir = $ScriptDir.TrimEnd('\') + '\'
    foreach ($pfx in $unsafePrefixes) {
        if ($normDir.StartsWith(($pfx.TrimEnd('\') + '\'), [StringComparison]::OrdinalIgnoreCase)) {
            $script:UnsafeDir = $true
            break
        }
    }
    if ($script:UnsafeDir) {
        Write-Host "  [WARN] Launch directory `"$ScriptDir`" is user-writable."
        Write-Host '         Move this script to an admin-only folder (e.g., C:\ProgramData\Scripts).'
        $ans = Read-TimedYesNo -Prompt 'Proceed from this user-writable directory anyway?' -Label 'Launch-Dir Security' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[STOPPED] Aborted because script was launched from a user-writable directory.',
                "Location: $ScriptDir",
                'Move this script to an administrator-only folder and re-run.'
            )
        }
        Write-Host "  [INFO] Proceeding from user-writable directory (logs redirected to $env:SystemRoot\Logs)."
    } else {
        Write-Host "  [PASS] `"$ScriptDir`" is outside common user-writable paths."
    }

    Initialize-SessionLog
    Enable-SleepGuard
    if ($script:QuickEditDisabled) {
        Write-Log '[Console] QuickEdit Mode disabled (SetConsoleMode -ENABLE_QUICK_EDIT_MODE); stray clicks will not pause execution.'
    } elseif ($script:QuickEditReason) {
        Write-Log "[Console] [WARN] QuickEdit anti-pause unavailable: $($script:QuickEditReason)."
    }
    $hostMode = if ($script:IsWindowsTerminal) { 'Windows Terminal (WT_SESSION + OSC 9;4 taskbar progress)' } else { 'Classic Console Host (conhost.exe fallback)' }
    Write-Log "[Console] Host environment: $hostMode"
    Write-Log '[Check 1/11] Administrator privileges confirmed.'
    Write-Log "[Check 1b/11] Launch dir: $ScriptDir (UnsafeDir=$($script:UnsafeDir))."
}

function Get-InstalledOsInfo {
    Write-Log '[System Info] Detecting installed Windows edition and build (Win 10 1507+ & Win 11 21H2-24H2)...'
    $cv        = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
    $osCim     = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction SilentlyContinue
    $osCaption = "$(Get-Prop $osCim 'Caption')".Trim()

    $script:OsName    = if ($osCaption) { $osCaption } else { "$(Get-Prop $cv 'ProductName' 'Windows')" }
    $script:OsEdition = "$(Get-Prop $cv 'EditionID')"
    $dispVer          = "$(Get-Prop $cv 'DisplayVersion')".Trim()
    $relId            = "$(Get-Prop $cv 'ReleaseId')".Trim()
    $verSource        = 'DisplayVersion'
    if ($dispVer) {
        $script:OsVersion = $dispVer
    } elseif ($relId) {
        $script:OsVersion = $relId
        $verSource        = 'ReleaseId (Win 10 1507-2004 / LTSC)'
    } else {
        $script:OsVersion = 'N/A'
        $verSource        = 'Unavailable'
    }

    $curBuild = "$(Get-Prop $cv 'CurrentBuild')".Trim()
    if (-not $curBuild) { $curBuild = "$(Get-Prop $cv 'CurrentBuildNumber')".Trim() }
    $script:OsBuild = $curBuild

    $bParsed = 0
    if ([int]::TryParse(($script:OsBuild -replace '[^0-9]',''), [ref]$bParsed)) {
        $script:OsBuildInt = $bParsed
    }
    $ubrVal         = Get-Prop $cv 'UBR' $null
    $script:OsUbr   = if ($null -ne $ubrVal -and "$ubrVal" -ne '') { "$ubrVal" } else { 'N/A' }
    $script:OsType  = "$(Get-Prop $cv 'InstallationType')"
    $script:OsFamily = if ($script:OsBuildInt -ge 22000) { 'Windows 11' } elseif ($script:OsBuildInt -ge 10240) { 'Windows 10' } else { 'Windows' }

    Write-Log "  OS Family        : $($script:OsFamily)"
    Write-Log "  OS Name          : $($script:OsName)"
    Write-Log "  EditionID        : $($script:OsEdition)"
    Write-Log "  Version          : $($script:OsVersion) [$verSource]"
    Write-Log "  CurrentBuild     : $($script:OsBuild) (UBR: $($script:OsUbr))"
    Write-Log "  InstallationType : $($script:OsType)"
    if ($script:OsBuildInt -ge 26200) {
        Write-Log '  [INFO] Windows 11 25H2+ detected (Build >= 26200); windows11_repair.cmd is the streamlined primary script for this build.'
    }
    if ($script:OsEdition -match 'Enterprise|Education|IoT') {
        Write-Log "  [SANITY NOTE] Business/Enterprise/LTSC/Education edition detected ($($script:OsEdition))."
        Write-Log "                Standard Home/Pro consumer USBs do NOT contain $($script:OsEdition) source files."
    }
}

function Test-RuntimeAndLocks {
    $osLabel = $script:OsFamily
    Write-Log '[Check 2/11] Checking Windows runtime mode (WinPE/WinRE and Safe Mode)...'
    if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\MiniNT') {
        Write-Log '  [FAIL] MiniNT registry key is PRESENT (WinPE/WinRE).'
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[ERROR] Windows PE / WinRE environment detected (MiniNT key present).',
            "DISM /Online is not supported in WinPE (Error 50). Boot into normal $osLabel and re-run."
        )
    }
    if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\SafeBoot\Option') {
        Write-Log '  [FAIL] SafeBoot\Option registry key is PRESENT (Safe Mode).'
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[ERROR] Windows Safe Mode detected.',
            "Core servicing services cannot run online repairs in Safe Mode. Boot into normal $osLabel and re-run."
        )
    }
    Write-Log '  [PASS] Normal Windows runtime environment confirmed.'

    Write-Log '[Check 3/11] Checking for active dism, sfc, or TiWorker processes...'
    if (Get-Process -Name 'dism' -ErrorAction SilentlyContinue) {
        Write-Log '  [FAIL] Another dism.exe process is currently RUNNING.'
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[ERROR] Another DISM process is already running.',
            'Wait for the active DISM operation to finish, then re-run.'
        )
    }
    if (Get-Process -Name 'sfc' -ErrorAction SilentlyContinue) {
        Write-Log '  [FAIL] Another sfc.exe process is currently RUNNING.'
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[ERROR] Another SFC process is already running.',
            'Wait for the active SFC scan to finish, then re-run.'
        )
    }
    if (-not (Get-Process -Name 'TiWorker' -ErrorAction SilentlyContinue)) {
        Write-Log '  [PASS] No active dism, sfc, or TiWorker processes found.'
        return
    }
    Write-Log '  [WARN] TiWorker.exe (Windows Modules Installer Worker) is currently RUNNING.'
    $ans = Read-TimedYesNo -Prompt 'Continue while TiWorker.exe is running?' -Label 'TiWorker.exe' -TimeoutSeconds 90 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[STOPPED] Aborted while Windows Modules Installer Worker (TiWorker.exe) is active.',
            'Wait for background Windows Update/servicing activity to finish and re-run.'
        )
    }
}

function Test-DiskAndReboot {
    Write-Log "[Check 4/11] Checking NTFS dirty bit on $env:SystemDrive (Win32_Volume.DirtyBitSet)..."
    $fsOut = & "$env:SystemRoot\System32\fsutil.exe" dirty query $env:SystemDrive 2>&1
    Write-LogOnly "  [fsutil] $($fsOut -join ' ')"
    $vol      = Get-CimInstance -ClassName Win32_Volume -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction SilentlyContinue
    $dirtyVal = Get-Prop $vol 'DirtyBitSet' $null
    Write-Log "  [Result] Win32_Volume.DirtyBitSet = $(if ($null -eq $dirtyVal) { '(unverified/null)' } else { $dirtyVal })"

    if ($null -eq $dirtyVal) {
        Write-Log "  [WARN] Could not verify NTFS dirty bit on $env:SystemDrive via CIM (Win32_Volume returned null); review fsutil output in session log."
        $ans = Read-TimedYesNo -Prompt 'NTFS dirty bit could not be verified via CIM. Continue anyway?' -Label 'NTFS Dirty Bit Unverified' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[WARNING] Could not verify NTFS volume health via Win32_Volume.DirtyBitSet.',
                "Inspect fsutil dirty query $env:SystemDrive output in the session log or verify WMI health before retrying."
            )
        }
    } elseif ($dirtyVal -eq $true) {
        Write-Log "  [WARN] Drive $env:SystemDrive is flagged as DIRTY."
        $ans = Read-TimedYesNo -Prompt 'Continue with DISM/SFC anyway?' -Label 'NTFS Dirty Bit' -TimeoutSeconds 120 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[WARNING] Manual action by a technician is recommended.',
                "Drive $env:SystemDrive is flagged as DIRTY. Do not run DISM/SFC until disk errors are resolved.",
                "Recommended command to run manually: chkdsk $env:SystemDrive /f"
            )
        }
    } else {
        Write-Log "  [PASS] Volume $env:SystemDrive is clean (DirtyBitSet = False)."
    }

    Write-Log '[Check 5/11] Checking for pending servicing reboots (CBS, WU, pending.xml)...'
    $rebootPending = (
        (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or
        (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootInProgress') -or
        (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\PackagesPending') -or
        (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or
        (Test-Path -LiteralPath "$env:SystemRoot\WinSxS\pending.xml")
    )
    if (-not $rebootPending) {
        Write-Log '  [PASS] No pending servicing reboot detected.'
        return
    }
    Write-Log '  [WARN] Pending servicing reboot or incomplete transaction detected.'
    $ans = Read-TimedYesNo -Prompt 'Schedule a reboot in 2 minutes? (closes open apps)' -Label 'Pending Reboot' -TimeoutSeconds 30 -Default 'Y'
    if ($ans -eq 'Y') { Invoke-ScheduledReboot }
    if ($ans -eq 'CANCEL') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[STOPPED] Cancelled by user during pending reboot check.',
            'Reboot your PC and re-run when ready.'
        )
    }
    Write-Log '  [INFO] Continuing despite pending reboot per user selection.'
}

function Find-LocalMediaCandidate {
    $foundMedia = $null; $foundType = $null; $foundSwm = $null; $swmPattern = $null
    $archSub    = if ([Environment]::Is64BitOperatingSystem) { 'x64' } else { 'x86' }

    foreach ($drv in ([IO.DriveInfo]::GetDrives() | Where-Object { $_.Name -match '^[D-Z]:\\$' })) {
        $ltr = $drv.Name.Substring(0,2)
        if (-not $drv.IsReady) {
            Write-Log "  [Drive] $ltr (Type: $($drv.DriveType), Format: NOT_READY)"
            continue
        }
        Write-Log "  [Drive] $ltr (Type: $($drv.DriveType), Format: $($drv.DriveFormat))"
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
                Write-Log "    [MATCH] Found $($cand.Path)"
                break
            }
        }
        if ($foundMedia -or $foundSwm) { continue }

        foreach ($swm in @("$ltr\sources\install.swm", "$ltr\$archSub\sources\install.swm")) {
            if (Test-Path -LiteralPath $swm) {
                $foundSwm   = $swm
                $swmPattern = Join-Path ([IO.Path]::GetDirectoryName($swm)) 'install*.swm'
                Write-Log "    [MATCH] Found split FAT32 WIM $swm"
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

function Resolve-RepairSource {
    $osLabel = $script:OsFamily
    Write-Log '[Check 6/11] Scanning ready drives D:-Z: for Windows USB or mounted ISO media...'
    Update-RepairProgress -Stage 'Tier 2: Repair Source' -Operation "Scanning drives for $osLabel USB/ISO/SWM media" -Percent 15

    $scan         = Find-LocalMediaCandidate
    $selectedFile = $null
    $isSplitSwm   = $false

    if ($scan.MediaPath) {
        $ans = Read-TimedYesNo -Prompt "Use detected media ($($scan.MediaPath)) as local DISM /RestoreHealth source?" -Label 'Local USB/ISO Media' -TimeoutSeconds 90 -Default 'N'
        if ($ans -eq 'Y') { $selectedFile = $scan.MediaPath }
        elseif ($ans -eq 'CANCEL') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @('[STOPPED] Cancelled during media source selection.')
        }
    } elseif ($scan.SwmPath) {
        $ans = Read-TimedYesNo -Prompt "Export an edition from split FAT32 USB ($($scan.SwmPath)) to temp WIM on $env:SystemDrive?" -Label 'Split SWM Export' -TimeoutSeconds 90 -Default 'N'
        if ($ans -eq 'Y') { $selectedFile = $scan.SwmPath; $isSplitSwm = $true }
        elseif ($ans -eq 'CANCEL') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @('[STOPPED] Cancelled during split USB media selection.')
        }
    } else {
        Write-Log '  [PASS] No USB/ISO installation media detected on D:-Z:; using online Windows Update.'
    }

    if (-not $selectedFile) {
        return [PSCustomObject]@{ UseLocalMedia = $false; DismSourceArg = $null }
    }

    Write-Log "  [Running] Get-WindowsImageCompat -ImagePath `"$selectedFile`""
    $images = @(Get-WindowsImageCompat -ImagePath $selectedFile)
    foreach ($img in $images) {
        Write-Host ("    Index {0}: {1}" -f $img.ImageIndex, $img.ImageName)
        Write-LogOnly ("    [Image] Index=$($img.ImageIndex) Name=$($img.ImageName)")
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
    Write-Log "  [Auto-Match] Suggested index for $($script:OsEdition): $defaultIdx"

    $validIndices = @($images | ForEach-Object { [int]$_.ImageIndex })
    $chosenIdx    = Read-TimedIndex -Prompt 'Enter the Index number matching your Windows edition' -Label 'Media Image Index' -ValidIndices $validIndices -DefaultIndex $defaultIdx -TimeoutSeconds 90
    if ($chosenIdx -lt 0) {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @('[STOPPED] Cancelled during Windows media image index selection.')
    }
    if ($validIndices -notcontains $chosenIdx) {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            "[ERROR] Invalid image index entered ($chosenIdx).",
            "Valid indices for this media: $($validIndices -join ', ').",
            'Re-run and select a valid image index.'
        )
    }

    $detail  = Get-WindowsImageCompat -ImagePath $selectedFile -Index $chosenIdx
    $spBuild = Get-Prop $detail 'SPBuild' 'N/A'
    Write-Log "  [Selected Media] Index=$($detail.ImageIndex) | Name=$($detail.ImageName) | Version=$($detail.Version) | SPBuild=$spBuild"

    $osBuildInt    = $script:OsBuildInt
    $mediaBuildInt = 0
    [version]$mediaVer = $null
    if ([version]::TryParse("$($detail.Version)", [ref]$mediaVer)) { $mediaBuildInt = $mediaVer.Build }

    $buildDiffers     = $false
    $sharedEnablement = $false
    if ($osBuildInt -gt 0 -and $mediaBuildInt -gt 0 -and $mediaBuildInt -ne $osBuildInt) {
        $win10v19Shared = ($osBuildInt -ge 18362 -and $osBuildInt -le 18363 -and $mediaBuildInt -ge 18362 -and $mediaBuildInt -le 18363)
        $win10Shared    = ($osBuildInt -ge 19041 -and $osBuildInt -le 19045 -and $mediaBuildInt -ge 19041 -and $mediaBuildInt -le 19045)
        $win11Shared    = ($osBuildInt -ge 22621 -and $osBuildInt -le 22631 -and $mediaBuildInt -ge 22621 -and $mediaBuildInt -le 22631)
        if ($win10v19Shared -or $win10Shared -or $win11Shared) {
            $sharedEnablement = $true
        } else {
            $buildDiffers = $true
        }
    } elseif ($osBuildInt -gt 0 -and $mediaBuildInt -eq 0) {
        $buildDiffers = ("$($detail.Version)" -notlike "*$osBuildInt*")
    }

    if ($sharedEnablement) {
        Write-Log "  [INFO] Shared enablement-package servicing branch matched (Media build $mediaBuildInt vs OS build $osBuildInt)."
        Write-Log '         Base WIM is branch-compatible; if DISM reports 0x800f081f due to newer cumulative updates, use refreshed media or Windows Update.'
    }

    $mismatch = $false
    if ($buildDiffers) {
        $mismatch = $true
        Write-Log "  [SANITY WARN] Media version ($($detail.Version)) differs from installed build ($($script:OsBuild))!"
        if (($osBuildInt -ge 22000 -and $mediaBuildInt -gt 0 -and $mediaBuildInt -lt 22000) -or ($osBuildInt -lt 22000 -and $mediaBuildInt -ge 22000)) {
            Write-Log '  [OS FAMILY MISMATCH] Selected media and installed OS are different Windows generations (Windows 10 vs Windows 11)!'
        }
        if ($osBuildInt -ge 26100) {
            Write-Log '  [24H2 NOTE] Windows 11 24H2 uses checkpoint cumulative updates; an older base ISO may trigger 0x800f081f/0x800f0915.'
        }
    }
    if ($script:OsEdition -match 'Enterprise|Education|IoT' -and $detail.ImageName -notmatch 'Enterprise|Education|Business|IoT') {
        $mismatch = $true
        Write-Log "  [SANITY WARN] Installed edition ($($script:OsEdition)) differs from selected media ($($detail.ImageName))!"
    }
    if ($mismatch) {
        $ans = Read-TimedYesNo -Prompt "Media differs from installed Windows ($($script:OsEdition) / $($script:OsBuild)). Use anyway?" -Label 'Media Mismatch' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[STOPPED] Aborted due to Windows media edition/build mismatch.',
                "Installed: $($script:OsName) ($($script:OsEdition), Build $($script:OsBuild))",
                "Selected : $($detail.ImageName) (Version $($detail.Version))",
                "Use matching $osLabel media or run online Windows Update mode."
            )
        }
    }

    if ($isSplitSwm) {
        $sysDriveLtr = $env:SystemDrive.Substring(0,1)
        $freeGb      = [int][Math]::Floor((Get-PSDrive -Name $sysDriveLtr -PSProvider FileSystem).Free / 1GB)
        Write-Log "  [Disk Check] Free space on $env:SystemDrive before .swm export: $freeGb GB (8 GB recommended)."
        if ($freeGb -lt 8) {
            $ans = Read-TimedYesNo -Prompt "Low disk space ($freeGb GB free) for temp WIM export. Continue anyway?" -Label 'Low-Space SWM Export' -TimeoutSeconds 90 -Default 'N'
            if ($ans -ne 'Y') {
                Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                    "[STOPPED] Insufficient disk space ($freeGb GB free) for split USB export.",
                    "Free at least 8 GB on $env:SystemDrive or run online Windows Update mode."
                )
            }
        }
        $script:TempWim = "$env:SystemRoot\Temp\dism_usb_source.wim"
        Remove-TempWim
        $script:TempWim = "$env:SystemRoot\Temp\dism_usb_source.wim"
        Update-RepairProgress -Stage 'Tier 2: Exporting Split WIM' -Operation 'Exporting FAT32 install.swm to temporary WIM' -Percent 20
        Write-Log "  [Running] dism.exe /Export-Image /SourceImageFile:`"$selectedFile`" /SWMFile:`"$($scan.SwmPattern)`" /SourceIndex:$chosenIdx /DestinationImageFile:`"$($script:TempWim)`" /CheckIntegrity"
        & "$env:SystemRoot\System32\dism.exe" /Export-Image "/SourceImageFile:$selectedFile" "/SWMFile:$($scan.SwmPattern)" "/SourceIndex:$chosenIdx" "/DestinationImageFile:$($script:TempWim)" /CheckIntegrity
        if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
        $dismSourceArg = "/Source:WIM:$($script:TempWim):1"
    } else {
        $dismSourceArg = "/Source:$($scan.MediaType):${selectedFile}:${chosenIdx}"
    }

    Write-Log "  [PASS] Configured offline DISM source: $dismSourceArg /LimitAccess"
    return [PSCustomObject]@{ UseLocalMedia = $true; DismSourceArg = $dismSourceArg }
}

function Test-ServicesAndNetwork {
    param([bool]$UseLocalMedia)

    $osLabel = $script:OsFamily
    Update-RepairProgress -Stage 'Tier 3: Services & Connectivity' -Operation 'Checking servicing services, WSUS policy, and NCSI' -Percent 25
    Write-Log '[Check 7/11] Checking required Windows servicing services (Get-Service + Registry/CIM fallback)...'
    foreach ($svcName in @('TrustedInstaller','CryptSvc')) {
        $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        $st  = Get-ServiceStartTypeCompat -ServiceObj $svc -ServiceName $svcName
        $ss  = Get-Prop $svc 'Status' 'Missing'
        Write-Log "  [$svcName] StartType=$st Status=$ss"
        if (-not $svc -or $st -eq 'Disabled') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                "[ERROR] Required servicing service '$svcName' is DISABLED or missing.",
                "Enable '$svcName' in services.msc before running repairs."
            )
        }
    }

    if ($UseLocalMedia) {
        Write-Log '  [PASS] Core local servicing services enabled.'
        Write-Log '[Check 8/11] [SKIP] Local USB/ISO mode active (/LimitAccess) - WSUS check skipped.'
        Write-Log '[Check 9/11] [SKIP] Local USB/ISO mode active (/LimitAccess) - NCSI connectivity check skipped.'
        return
    }

    foreach ($svcName in @('wuauserv','BITS')) {
        $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        $st  = Get-ServiceStartTypeCompat -ServiceObj $svc -ServiceName $svcName
        $ss  = Get-Prop $svc 'Status' 'Missing'
        Write-Log "  [$svcName] StartType=$st Status=$ss"
        if (-not $svc -or $st -eq 'Disabled') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                "[ERROR] Required online servicing service '$svcName' is DISABLED.",
                "Enable '$svcName' in services.msc or attach matching $osLabel USB/ISO media."
            )
        }
    }

    $wu = Get-Service -Name 'wuauserv'
    if ($wu.Status -ne 'Running') {
        Write-Log '  [INFO] Starting wuauserv...'
        try { Start-Service -Name 'wuauserv' -ErrorAction Stop } catch {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[ERROR] Failed to start Windows Update service (wuauserv).',
                "Check Event Viewer or attach matching $osLabel USB/ISO media for offline repair."
            )
        }
    }
    Write-Log '  [PASS] Online servicing services enabled and wuauserv is Running.'

    Write-Log '[Check 8/11] Checking WSUS policy redirect (UseWUServer & RepairContentServerSource)...'
    $au    = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -Name 'UseWUServer' -ErrorAction SilentlyContinue
    $srv   = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Servicing' -Name 'RepairContentServerSource' -ErrorAction SilentlyContinue
    $useWu = Get-Prop $au 'UseWUServer' 0
    $rcss  = Get-Prop $srv 'RepairContentServerSource' 0
    if ($useWu -eq 1 -and $rcss -eq 2) {
        Write-Log '  [PASS] WSUS policy (UseWUServer=1) is active, but RepairContentServerSource=2 permits direct Windows Update repair content.'
    } elseif ($useWu -eq 1) {
        Write-Log '  [WARN] WSUS policy (UseWUServer=1) detected without RepairContentServerSource=2; DISM /RestoreHealth may fail with 0x800f081f or 0x800f0954.'
        $ans = Read-TimedYesNo -Prompt 'Continue despite WSUS policy?' -Label 'WSUS Policy' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[STOPPED] Aborted due to WSUS policy redirect (UseWUServer=1).',
                "Attach matching $osLabel USB/ISO media and re-run, or enable RepairContentServerSource=2 in Group Policy."
            )
        }
    } else {
        Write-Log '  [PASS] No WSUS policy redirect (UseWUServer=1) detected.'
    }

    Write-Log '[Check 9/11] Checking Microsoft NCSI connectivity (msftconnecttest.com -> msftncsi.com fallback)...'
    $ncsiOk      = $false
    $ncsiMatched = ''
    foreach ($ep in @(
        @{ Uri = 'http://www.msftconnecttest.com/connecttest.txt'; Expect = 'Microsoft Connect Test' },
        @{ Uri = 'http://www.msftncsi.com/ncsi.txt';               Expect = 'Microsoft NCSI' }
    )) {
        try {
            $resp = Invoke-WebRequest -Uri $ep.Uri -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            if ($resp.StatusCode -eq 200 -and $resp.Content -like "*$($ep.Expect)*") {
                $ncsiOk      = $true
                $ncsiMatched = "$($ep.Uri) ($($ep.Expect))"
                break
            }
        } catch {}
    }
    if (-not $ncsiOk) {
        Write-Log '  [WARN] Cannot reach Microsoft NCSI endpoints (msftconnecttest.com / msftncsi.com - offline or captive portal).'
        $ans = Read-TimedYesNo -Prompt 'Continue without verified Microsoft connectivity?' -Label 'NCSI Connectivity' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[STOPPED] Aborted due to no connectivity to Microsoft servers.',
                "Verify internet/firewall access or attach matching $osLabel USB/ISO media."
            )
        }
    } else {
        Write-Log "  [PASS] Microsoft NCSI connectivity verified via $ncsiMatched."
    }
}

function Test-PowerAndDisk {
    Update-RepairProgress -Stage 'Tier 4: Power & Disk Space' -Operation 'Checking AC power and system drive free space' -Percent 35
    Write-Log '[Check 10/11] Checking power source (Get-CimInstance Win32_Battery)...'
    $bats            = @(Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue)
    $batStates       = @($bats | ForEach-Object { Get-Prop $_ 'BatteryStatus' $null } | Where-Object { $null -ne $_ })
    $hasAcOrCharging = [bool]($batStates | Where-Object { $_ -in @(2,6,7,8,9) })
    $hasDischarging  = [bool]($batStates | Where-Object { $_ -in @(1,4,5) })
    if ($batStates.Count -gt 0 -and -not $hasAcOrCharging -and $hasDischarging) {
        Write-Log "  [WARN] System is running on battery power (BatteryStatus: $($batStates -join ','))."
        $ans = Read-TimedYesNo -Prompt 'Continue on battery power anyway?' -Label 'Battery Power' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[STOPPED] Aborted because device is running on battery power.',
                'Connect AC power and re-run.'
            )
        }
    } else {
        Write-Log '  [PASS] AC power connected or desktop system.'
    }

    Write-Log "[Check 11/11] Checking free disk space on $env:SystemDrive (minimum 5 GB recommended)..."
    $driveLtr = $env:SystemDrive.Substring(0,1)
    $freeGb   = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
    if ($freeGb -ge 5) {
        Write-Log "  [PASS] Free disk space on $env:SystemDrive is $freeGb GB (>= 5 GB threshold)."
        return
    }

    Write-Log "  [WARN] Low disk space on $env:SystemDrive ($freeGb GB free)."
    $ans = Read-TimedYesNo -Prompt 'Run DISM component store analysis and cleanup now and continue?' -Label 'Low-Disk Cleanup' -TimeoutSeconds 90 -Default 'N'
    if ($ans -eq 'Y') {
        Write-Log '  [Running] dism.exe /Online /Cleanup-Image /AnalyzeComponentStore'
        & "$env:SystemRoot\System32\dism.exe" /Online /Cleanup-Image /AnalyzeComponentStore
        if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
        Write-Log '  [Running] Invoke-DismImageOp -Operation StartComponentCleanup'
        $cln = Invoke-DismImageOp -Operation 'StartComponentCleanup'
        if ($cln.RestartNeeded) { Invoke-ScheduledReboot }
        $freeGb = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
        Write-Log "  [PASS] Cleanup complete. Free space on $env:SystemDrive is now $freeGb GB."
    } elseif ($ans -eq 'N') {
        $cont = Read-TimedYesNo -Prompt 'Continue with DISM/SFC without running cleanup?' -Label 'Low-Disk Continue' -TimeoutSeconds 90 -Default 'N'
        if ($cont -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                "[STOPPED] Aborted due to low disk space ($freeGb GB free on $env:SystemDrive).",
                "Free up at least 5 GB on $env:SystemDrive and re-run."
            )
        }
    } else {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @('[STOPPED] Cancelled during low disk space check.')
    }
}

function Invoke-RepairPipeline {
    param(
        [bool]$UseLocalMedia,
        [string]$DismSourceArg
    )
    $osLabel = $script:OsFamily
    Write-Log '============================================================================'
    Write-Log '  All pre-flight sanity checks complete. Starting repair sequence...'
    Write-Log '============================================================================'

    Update-RepairProgress -Stage 'Step 1/4: DISM CheckHealth' -Operation 'Checking component store corruption flag' -Percent 45
    Write-Log '[Step 1/4] Running DISM CheckHealth (Repair-WindowsImage -> dism.exe fallback)...'
    $chRes = Invoke-DismImageOp -Operation 'CheckHealth'
    Write-Log "[PASS] CheckHealth complete (Engine=$($chRes.Engine)): ImageHealthState=$($chRes.ImageHealthState), RestartNeeded=$($chRes.RestartNeeded)"

    Update-RepairProgress -Stage 'Waiting for Step 2/4' -Operation '30s skippable wait before ScanHealth (press Enter to skip)' -Percent 50
    Wait-SkippableSeconds -Seconds 30 -NextStepLabel 'Step 2/4 (ScanHealth)'

    Update-RepairProgress -Stage 'Step 2/4: DISM ScanHealth' -Operation 'Scanning WinSxS component store (may take several minutes)' -Percent 55
    Write-Log '[Step 2/4] Running DISM ScanHealth (this may take several minutes)...'
    $scRes = Invoke-DismImageOp -Operation 'ScanHealth'
    Write-Log "[PASS] ScanHealth complete (Engine=$($scRes.Engine)): ImageHealthState=$($scRes.ImageHealthState), RestartNeeded=$($scRes.RestartNeeded)"

    if ($scRes.ImageHealthState -eq 'Healthy') {
        Write-Log '[PASS] No component store corruption detected by ScanHealth.'
        $ans = Read-TimedYesNo -Prompt 'No corruption was found. Run RestoreHealth and sfc /scannow anyway?' -Label 'Post-ScanHealth Override' -TimeoutSeconds 90 -Default 'N'
        if ($ans -eq 'N') {
            Update-RepairProgress -Stage 'Complete (Healthy)' -Operation 'No corruption detected; repairs skipped' -Percent 100
            Write-Log '[SKIP] Skipping RestoreHealth and sfc /scannow (component store is Healthy).'
            Write-Log 'Repair check complete. No repairs were required.'
            if ($script:SessionLog) { Write-Log "[INFO] Full session log saved to: $($script:SessionLog)" }
            exit 0
        }
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @('[STOPPED] Cancelled by user after ScanHealth (ImageHealthState=Healthy).')
        }
        Write-Log '[INFO] Running RestoreHealth and sfc /scannow anyway per user selection.'
    } else {
        Write-Log "[WARN] Component store corruption detected ($($scRes.ImageHealthState)). Proceeding to RestoreHealth and SFC..."
    }

    Update-RepairProgress -Stage 'Waiting for Step 3/4' -Operation '30s skippable wait before RestoreHealth (press Enter to skip)' -Percent 70
    Wait-SkippableSeconds -Seconds 30 -NextStepLabel 'Step 3/4 (RestoreHealth)'

    $rhMode = if ($UseLocalMedia) { 'Local USB/ISO Media' } else { 'Windows Update' }
    Update-RepairProgress -Stage 'Step 3/4: DISM RestoreHealth' -Operation "Repairing component store via $rhMode" -Percent 75
    if ($UseLocalMedia) {
        Write-Log "[Step 3/4] Running dism.exe /Online /Cleanup-Image /RestoreHealth $DismSourceArg /LimitAccess..."
        & "$env:SystemRoot\System32\dism.exe" /Online /Cleanup-Image /RestoreHealth $DismSourceArg /LimitAccess
        $rc = $LASTEXITCODE
        Write-Log "[Result] DISM RestoreHealth exited with code $rc."
        if ($rc -eq 3010) { Invoke-ScheduledReboot }
        if ($rc -ne 0) { Invoke-DismFailure -Code $rc }
    } else {
        Write-Log '[Step 3/4] Running DISM RestoreHealth via Windows Update (Repair-WindowsImage -> dism.exe fallback)...'
        $rhRes = Invoke-DismImageOp -Operation 'RestoreHealth'
        Write-Log "[PASS] RestoreHealth complete (Engine=$($rhRes.Engine)): ImageHealthState=$($rhRes.ImageHealthState), RestartNeeded=$($rhRes.RestartNeeded)"
        if ($rhRes.RestartNeeded) { Invoke-ScheduledReboot }
    }

    Update-RepairProgress -Stage 'Waiting for Step 4/4' -Operation '30s skippable wait before sfc /scannow (press Enter to skip)' -Percent 85
    Wait-SkippableSeconds -Seconds 30 -NextStepLabel 'Step 4/4 (sfc /scannow)'

    Update-RepairProgress -Stage 'Step 4/4: System File Checker' -Operation 'Running sfc.exe /scannow on protected system files' -Percent 90
    Write-Log '[Step 4/4] Running System File Checker (sfc.exe /scannow)...'
    & "$env:SystemRoot\System32\sfc.exe" /scannow
    $sfcErr = $LASTEXITCODE
    Write-Log "[Result] sfc.exe exited with code $sfcErr."

    $cbsLog = "$env:SystemRoot\Logs\CBS\CBS.log"
    if (Test-Path -LiteralPath $cbsLog) {
        Write-Log '[Info] Extracting recent [SR] entries from CBS.log to session log...'
        Select-String -LiteralPath $cbsLog -Pattern '\[SR\]' -ErrorAction SilentlyContinue |
            Select-Object -Last 15 | ForEach-Object { Write-LogOnly "  [CBS-SR] $($_.Line)" }
    }

    Update-RepairProgress -Stage 'Complete' -Operation 'Repair sequence finished' -Percent 100
    Write-Log 'Repair sequence complete.'
    $reb = Read-TimedYesNo -Prompt 'Do you want to restart your PC in 2 minutes? (closes open apps)' -Label 'Final Restart' -TimeoutSeconds 60 -Default 'N'
    if ($reb -eq 'Y') { Invoke-ScheduledReboot }

    if ($sfcErr -ne 0) {
        Show-RepairNotice -IsElevated -ExitCode $sfcErr -Lines @(
            "[WARNING] System File Checker (sfc /scannow) exited with code $sfcErr.",
            'Meaning: Unrepairable corrupt files found OR Windows Resource Protection could not complete.',
            "Step 1: Filter CBS.log for [SR] entries in $env:SystemRoot\Logs\CBS\CBS.log.",
            "Step 2: If corruption persists, re-run with matching $osLabel USB/ISO media or perform an in-place repair upgrade."
        )
    }
    if ($script:SessionLog) { Write-Log "[INFO] Full session log saved to: $($script:SessionLog)" }
}

# ============================================================================
# MAIN EXECUTION (Wrapped in try/finally so SleepGuard & TempWim ALWAYS clean up)
# ============================================================================
try {
    try { $script:OrigWindowTitle = $Host.UI.RawUI.WindowTitle } catch {}
    Disable-QuickEdit

    if ($env:WRAP_TARGET) {
        $wrapArgs = if ($env:WRAP_ARGS) { $env:WRAP_ARGS } else { '' }
        exit (Invoke-WrapTarget -TargetPath $env:WRAP_TARGET -TargetArgs $wrapArgs)
    }

    Invoke-TerminalSwitchPrompt -TargetScriptPath $ScriptPath -WindowTitle 'Windows 10/11 Compat System Repair'
    Update-RepairProgress -Stage 'Tier 1: Pre-Flight Checks' -Operation 'Verifying Administrator privileges and launch security' -Percent 5

    Write-Host '============================================================================'
    Write-Host "  Windows 10 & Windows 11 (24H2 & Older) Compat Repair Script (PS $($PSVersionTable.PSVersion))"
    Write-Host '============================================================================'
    Write-Host "[INFO] Script directory : $ScriptDir"
    Write-Host "[INFO] Working directory: $((Get-Location).Path) (locked to System32)"
    Write-Host ''

    Test-AdminAndLaunchDir
    Get-InstalledOsInfo
    Test-RuntimeAndLocks
    Test-DiskAndReboot

    $source = Resolve-RepairSource
    Test-ServicesAndNetwork -UseLocalMedia $source.UseLocalMedia
    Test-PowerAndDisk
    Invoke-RepairPipeline -UseLocalMedia $source.UseLocalMedia -DismSourceArg $source.DismSourceArg
    exit 0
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
