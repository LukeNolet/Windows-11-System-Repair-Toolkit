@echo off
setlocal EnableExtensions
echo [INFO] steps\09_dism_health_scan.cmd - Steps 1-2: CheckHealth, ScanHealth & Gate
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
# ------------------------------------------------------------------------
# REPAIR PIPELINE (CheckHealth -> ScanHealth -> Conditional Gate -> RestoreHealth -> SFC)
# ------------------------------------------------------------------------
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
