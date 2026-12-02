@echo off
setlocal EnableExtensions
echo [INFO] lib\logging.cmd - Session log and reparse point check
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\logging.cmd of the modular System Repair Toolkit v2.2.1.
# The same functions are in windows11_repair.cmd and windows_repair_compat.cmd;
# scripts/verify_toolkit.mjs fails the build if they drift apart.

function Write-RtLog {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Message)
    Write-Host $Message
    Write-RtLogOnly $Message
}

function Write-RtLogOnly {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Message)
    if (-not $script:SessionLog) { return }
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Add-Content -LiteralPath $script:SessionLog -Value "[$ts] $Message" -Encoding UTF8 -ErrorAction SilentlyContinue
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
    if ($env:TOOLKIT_NO_LOG -eq '1') {
        $script:SessionLog = $null
        Write-Host '[INFO] Session log file disabled (/NoLog).'
        return
    }

    $ts       = Get-Date -Format 'yyyyMMdd_HHmmss'
    $logName  = "dism_repair_$($env:COMPUTERNAME)_$ts.log"
    $primary  = Join-Path $ScriptDir $logName
    $fallback = Join-Path "$env:SystemRoot\Logs" $logName
    $target   = if ($script:UnsafeDir -or (Test-RtIsReparsePoint $primary)) { $fallback } else { $primary }

    $header = @(
        '============================================================================',
        "  SYSTEM REPAIR SESSION LOG  $([IO.Path]::GetFileName($ScriptPath))  [$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')]",
        '============================================================================',
        "Tool       : $($env:TOOL_NAME) v$($env:TOOL_VERSION)",
        "Script dir : $ScriptDir",
        "Unsafe dir : $($script:UnsafeDir)",
        "PowerShell : $($PSVersionTable.PSVersion) ($($env:TOOLKIT_PS_ENGINE))",
        "Computer   : $($env:COMPUTERNAME)",
        '============================================================================'
    )

    foreach ($candidate in @($target, $fallback)) {
        try {
            Set-Content -LiteralPath $candidate -Value $header -Encoding UTF8 -ErrorAction Stop
            $script:SessionLog = $candidate
            break
        } catch {
            $script:SessionLog = $null
        }
    }
    if ($script:SessionLog) {
        Write-Host "[INFO] Session log: $($script:SessionLog)"
    } else {
        Write-Host '[WARN] Could not create a session log file; continuing without one.'
    }
}
