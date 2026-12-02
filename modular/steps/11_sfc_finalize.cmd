@echo off
setlocal EnableExtensions
echo [INFO] steps\11_sfc_finalize.cmd - Step 7: SFC scan, summary and restart offer
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\11_sfc_finalize.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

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
