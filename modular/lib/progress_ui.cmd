@echo off
setlocal EnableExtensions
echo [INFO] lib\progress_ui.cmd - Step tracking, run summary and native tool runner with live status
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\progress_ui.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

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
