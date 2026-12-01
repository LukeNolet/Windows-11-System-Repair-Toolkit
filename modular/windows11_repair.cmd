@echo off
setlocal EnableExtensions
set "SCRIPT_PATH=%~f0"
set "SCRIPT_DIR=%~dp0"
set "TOOLKIT_FORCE_PS5="
set "TOOLKIT_NON_INTERACTIVE="
set "TOOLKIT_SKIP_WT_PROMPT="
set "TOOLKIT_NO_LOG="
set "TOOLKIT_ALLOW_SCROLL="
set "WRAP_TARGET="
set "WRAP_ARGS="

:parse_args
if "%~1"=="" goto :args_done
if /i "%~1"=="/ForcePS5"       (set "TOOLKIT_FORCE_PS5=1"& shift& goto :parse_args)
if /i "%~1"=="-ForcePS5"       (set "TOOLKIT_FORCE_PS5=1"& shift& goto :parse_args)
if /i "%~1"=="/NonInteractive" (set "TOOLKIT_NON_INTERACTIVE=1"& shift& goto :parse_args)
if /i "%~1"=="-NonInteractive" (set "TOOLKIT_NON_INTERACTIVE=1"& shift& goto :parse_args)
if /i "%~1"=="/NoWT"           (set "TOOLKIT_SKIP_WT_PROMPT=1"& shift& goto :parse_args)
if /i "%~1"=="-NoWT"           (set "TOOLKIT_SKIP_WT_PROMPT=1"& shift& goto :parse_args)
if /i "%~1"=="/NoLog"          (set "TOOLKIT_NO_LOG=1"& shift& goto :parse_args)
if /i "%~1"=="-NoLog"          (set "TOOLKIT_NO_LOG=1"& shift& goto :parse_args)
if /i "%~1"=="/AllowScroll"    (set "TOOLKIT_ALLOW_SCROLL=1"& shift& goto :parse_args)
if /i "%~1"=="-AllowScroll"    (set "TOOLKIT_ALLOW_SCROLL=1"& shift& goto :parse_args)
set "WRAP_TARGET=%~f1"
shift
:wrap_argloop
if "%~1"=="" goto :args_done
set "WRAP_ARGS=%WRAP_ARGS% %1"
shift
goto :wrap_argloop

:args_done
set "SYS_DIR=%SystemRoot%\System32"
if defined PROCESSOR_ARCHITEW6432 if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "SYS_DIR=%SystemRoot%\Sysnative"
set "PF64=%ProgramFiles%"
if defined ProgramW6432 set "PF64=%ProgramW6432%"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"
if not "%TOOLKIT_FORCE_PS5%"=="1" if exist "%PF64%\PowerShell\7\pwsh.exe" set "PS_EXE=%PF64%\PowerShell\7\pwsh.exe"
cd /d "%SYS_DIR%"
set "PATH=%SYS_DIR%;%SystemRoot%;%SYS_DIR%\Wbem;%SYS_DIR%\WindowsPowerShell\v1.0"
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "$raw = [IO.File]::ReadAllText($env:SCRIPT_PATH); $m = '#===PS1_' + 'START==='; $i = $raw.IndexOf($m); if ($i -lt 0) { Write-Host '[ERROR] Embedded payload not found.'; exit 1 }; & ([ScriptBlock]::Create($raw.Substring($i + $m.Length)))"
exit %errorlevel%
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
