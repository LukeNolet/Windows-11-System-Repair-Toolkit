@echo off
setlocal EnableExtensions
set "SCRIPT_PATH=%~f0"
set "SCRIPT_DIR=%~dp0"
set "WRAP_TARGET="
set "WRAP_ARGS="
if "%~1"=="" goto :wrap_done
set "WRAP_TARGET=%~f1"
shift
:wrap_argloop
if "%~1"=="" goto :wrap_done
set "WRAP_ARGS=%WRAP_ARGS% %1"
shift
goto :wrap_argloop
:wrap_done
cd /d "%SystemRoot%\System32"
set "PATH=%SystemRoot%\System32;%SystemRoot%;%SystemRoot%\System32\Wbem;%SystemRoot%\System32\WindowsPowerShell\v1.0"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -Command "$raw = [IO.File]::ReadAllText($env:SCRIPT_PATH); $m = '#===PS1_' + 'START==='; $i = $raw.IndexOf($m); if ($i -lt 0) { Write-Host '[ERROR] Embedded payload not found.'; exit 1 }; & ([ScriptBlock]::Create($raw.Substring($i + $m.Length)))"
exit %errorlevel%
#===PS1_START===
if ($PSVersionTable.PSVersion.Major -lt 5) { Write-Host '[ERROR] PowerShell 5.1 or later is required.'; exit 1 }
<#
.SYNOPSIS
    Windows 11 System Repair Script - Fully Modular Orchestrator (PowerShell 5.1)
.DESCRIPTION
    Dot-sources 10 reusable lib\*.cmd utility modules and executes 11 granular steps\*.cmd
    modules inside one shared elevated PowerShell 5.1 session. Also supports drag-and-drop
    any .cmd/.bat/.ps1 script onto windows11_repair.cmd for session-only anti-pause execution.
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
        Write-Host 'Extract the full windows11_repair_modular folder (keeping lib\ and steps\ intact).'
        exit 1
    }
}

# Load all 10 reusable library modules into the shared session scope
foreach ($lib in $libModules) {
    . (Get-CmdModuleBlock -RelativePath $lib)
}

try {
    try { $script:OrigWindowTitle = $Host.UI.RawUI.WindowTitle } catch {}
    Disable-QuickEdit

    # Integrated session-only anti-pause runner: drag/drop or pass any .cmd/.bat/.ps1 script
    if ($env:WRAP_TARGET) {
        $wrapPath = $env:WRAP_TARGET
        if (-not (Test-Path -LiteralPath $wrapPath)) {
            Write-Host "[ERROR] Target script not found: $wrapPath"
            exit 1
        }
        if ($wrapPath.Equals($ScriptPath, [StringComparison]::OrdinalIgnoreCase)) {
            Write-Host '[ERROR] Cannot wrap windows11_repair.cmd inside itself.'
            exit 1
        }
        $wrapName = [IO.Path]::GetFileName($wrapPath)
        $wrapDir  = Split-Path -LiteralPath $wrapPath -Parent
        $wrapExt  = [IO.Path]::GetExtension($wrapPath).ToLowerInvariant()
        $wrapArgs = if ($env:WRAP_ARGS) { $env:WRAP_ARGS } else { '' }
        $gTag     = if ($script:QuickEditDisabled) { 'Anti-Pause: ON' } else { 'Anti-Pause: OFF' }
        try { $Host.UI.RawUI.WindowTitle = "[RUNNING | $gTag] $wrapName" } catch {}
        Write-Host "[Anti-Pause] Session-only QuickEdit disabled ($gTag). Running: $wrapPath"
        if ($wrapExt -eq '.ps1') {
            $proc = Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
                -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$wrapPath`"$wrapArgs" `
                -WorkingDirectory $wrapDir -NoNewWindow -Wait -PassThru
        } elseif ($wrapExt -eq '.cmd' -or $wrapExt -eq '.bat') {
            $proc = Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" `
                -ArgumentList "/c `"`"$wrapPath`"$wrapArgs`"" `
                -WorkingDirectory $wrapDir -NoNewWindow -Wait -PassThru
        } else {
            $proc = Start-Process -FilePath $wrapPath -ArgumentList $wrapArgs.Trim() `
                -WorkingDirectory $wrapDir -NoNewWindow -Wait -PassThru
        }
        exit $proc.ExitCode
    }

    Invoke-TerminalSwitchPrompt -TargetScriptPath $ScriptPath -WindowTitle 'Windows 11 System Repair' -TimeoutSeconds 20
    Update-RepairProgress -Stage 'Tier 1: Pre-Flight Checks' -Operation 'Verifying Administrator privileges and launch security' -Percent 5

    Write-Host '============================================================================'
    Write-Host '  Windows 11 System Repair Script (Fully Modular PowerShell 5.1)'
    Write-Host '============================================================================'
    Write-Host "[INFO] Script directory : $ScriptDir"
    Write-Host "[INFO] Working directory: $((Get-Location).Path) (locked to System32)"
    Write-Host ''

    # Execute all 11 modular check & repair steps in shared session scope
    foreach ($step in $stepModules) {
        . (Get-CmdModuleBlock -RelativePath $step)
    }
}
catch {
    $hres = $_.Exception.HResult
    Write-Log "[ERROR] Unhandled exception (HResult=$hres): $($_.Exception.Message)"
    $invCmd = Get-Prop $_.InvocationInfo 'MyCommand' ''
    if ($invCmd -and "$invCmd" -like '*WindowsImage*') {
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
