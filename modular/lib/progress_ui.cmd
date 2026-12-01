@echo off
setlocal EnableExtensions
echo [INFO] lib\progress_ui.cmd - Live Write-Progress, Window Title & OSC 9;4 UI
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
$script:OrigWindowTitle = $null
$script:ProgStage       = 'Initializing'
$script:ProgOp          = 'Starting...'
$script:ProgPct         = 0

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
    try {
        Write-Progress -Id 1 -Activity "$osTag System Repair" -Completed
    } catch {}
    if ($null -ne $script:OrigWindowTitle) {
        try { $Host.UI.RawUI.WindowTitle = $script:OrigWindowTitle } catch {}
    }
}
