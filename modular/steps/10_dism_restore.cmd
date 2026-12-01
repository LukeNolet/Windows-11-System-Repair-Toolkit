@echo off
setlocal EnableExtensions
echo [INFO] steps\10_dism_restore.cmd - Step 3: DISM RestoreHealth
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
Update-RepairProgress -Stage 'Waiting for Step 3/4' -Operation '30s skippable wait before RestoreHealth (press Enter to skip)' -Percent 70
Wait-SkippableSeconds -Seconds 30 -NextStepLabel 'Step 3/4 (RestoreHealth)'

$rhMode = if ($useLocalMedia) { 'Local USB/ISO Media' } else { 'Windows Update' }
Update-RepairProgress -Stage 'Step 3/4: DISM RestoreHealth' -Operation "Repairing component store via $rhMode" -Percent 75
if ($useLocalMedia) {
    Write-Log "[Step 3/4] Running dism.exe /Online /Cleanup-Image /RestoreHealth $dismSourceArg /LimitAccess..."
    & "$env:SystemRoot\System32\dism.exe" /Online /Cleanup-Image /RestoreHealth $dismSourceArg /LimitAccess
    $rc = $LASTEXITCODE
    Write-Log "[Result] DISM RestoreHealth exited with code $rc."
    if ($rc -eq 3010) { Invoke-ScheduledReboot }
    if ($rc -ne 0) { Invoke-DismFailure -Code $rc }
} else {
    Write-Log '[Step 3/4] Running DISM RestoreHealth via Windows Update (Repair-WindowsImage -> dism.exe fallback)...'
    $rhRes = Invoke-DismImageOp -Operation 'RestoreHealth'
    Write-Log "[PASS] RestoreHealth complete (Engine=$($rhRes.Engine)): ImageHealthState=$($rhRes.ImageHealthState), RestartNeeded=$($rhRes.RestartNeeded)"
    if ($rhRes.RestartNeeded) { Invoke-ScheduledReboot }
}
