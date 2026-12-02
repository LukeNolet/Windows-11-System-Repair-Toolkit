@echo off
setlocal EnableExtensions
echo [INFO] lib\logging.cmd - Session log and reparse point check
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\logging.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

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
