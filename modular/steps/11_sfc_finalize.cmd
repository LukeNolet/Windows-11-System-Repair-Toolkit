@echo off
setlocal EnableExtensions
echo [INFO] steps\11_sfc_finalize.cmd - Step 4: SFC /scannow & Final Restart
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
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
    $osLabel = if ($script:OsFamily) { $script:OsFamily } else { 'Windows' }
    Show-RepairNotice -IsElevated -ExitCode $sfcErr -Lines @(
        "[WARNING] System File Checker (sfc /scannow) exited with code $sfcErr.",
        'Meaning: Unrepairable corrupt files found OR Windows Resource Protection could not complete.',
        "Step 1: Filter CBS.log for [SR] entries in $env:SystemRoot\Logs\CBS\CBS.log.",
        "Step 2: If corruption persists, re-run with matching $osLabel USB/ISO media or perform an in-place repair upgrade."
    )
}

if ($script:SessionLog) { Write-Log "[INFO] Full session log saved to: $($script:SessionLog)" }
exit 0
