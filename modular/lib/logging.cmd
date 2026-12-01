@echo off
setlocal EnableExtensions
echo [INFO] lib\logging.cmd - Per-PC Logging, Get-Prop & Symlink Check
echo [INFO] Reusable CMD/PowerShell 5.0/5.1/7.x subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
$script:SessionLog = $null
$script:UnsafeDir  = $false
$script:OsFamily   = 'Windows 10/11'
$script:OsBuildInt = 0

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

function Initialize-SessionLog {
    if ($env:TOOLKIT_NO_LOG -eq '1') {
        $script:SessionLog = $null
        Write-Host '[INFO] Session file logging disabled (/NoLog).'
        return
    }

    $ts      = Get-Date -Format 'yyyyMMdd_HHmmss'
    $logName = "dism_repair_$($env:COMPUTERNAME)_$ts.log"
    $primary = Join-Path $ScriptDir $logName
    $fallback = Join-Path "$env:SystemRoot\Logs" $logName

    $target = $primary
    if ($script:UnsafeDir -or (Test-IsReparsePoint $target)) {
        $target = $fallback
    }

    $header = @(
        '============================================================================',
        "  WINDOWS 10/11 SYSTEM REPAIR SESSION LOG [$(Get-Date -Format 'ddd MM/dd/yyyy HH:mm:ss.ff')]",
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
