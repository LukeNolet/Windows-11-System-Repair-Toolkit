@echo off
setlocal EnableExtensions
echo [INFO] steps\10_dism_restore.cmd - Step 6: DISM RestoreHealth
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\10_dism_restore.cmd of the modular System Repair Toolkit v2.2.0.
# The same functions are in windows11_repair.cmd and windows_repair_compat.cmd;
# scripts/verify_toolkit.mjs fails the build if they drift apart.

function Invoke-RestoreHealth {
    param(
        [bool]$UseLocalMedia,
        [string]$DismSourceArg
    )
    Wait-SkippableSeconds -Seconds 10 -NextStepLabel 'DISM RestoreHealth'
    $rhMode = if ($UseLocalMedia) { 'local media' } else { 'Windows Update' }
    Start-RepairStage -Index 6 -Name "DISM RestoreHealth ($rhMode)"
    Write-Log '  RestoreHealth can stay on one percentage for several minutes. The live status line and the window title show it is still working.'
    $srcArgs = if ($UseLocalMedia) { "$DismSourceArg /LimitAccess" } else { '' }
    $rhRes = Invoke-DismImageOp -Operation 'RestoreHealth' -SourceArgs $srcArgs
    $rhNote = if ($rhRes.RestartNeeded) { 'Repaired; restart needed' } else { 'Repaired' }
    Complete-RepairStage -Result $rhNote
}
