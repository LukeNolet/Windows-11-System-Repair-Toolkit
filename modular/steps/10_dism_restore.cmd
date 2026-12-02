@echo off
setlocal EnableExtensions
echo [INFO] steps\10_dism_restore.cmd - Step 6: DISM RestoreHealth
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\10_dism_restore.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Invoke-RtRestoreHealth {
    param(
        [bool]$UseLocalMedia,
        [string]$DismSourceArg
    )
    Wait-RtSkippableSeconds -Seconds 10 -NextStepLabel 'DISM RestoreHealth'
    $rhMode = if ($UseLocalMedia) { 'local media' } else { 'Windows Update' }
    Start-RtStage -Index 6 -Name "DISM RestoreHealth ($rhMode)"
    Write-RtLog '  RestoreHealth can stay on one percentage for several minutes. The live status line and the window title show it is still working.'
    $srcArgs = if ($UseLocalMedia) { "$DismSourceArg /LimitAccess" } else { '' }
    $rhRes = Invoke-RtDismImageOp -Operation 'RestoreHealth' -SourceArgs $srcArgs
    $rhNote = if ($rhRes.RestartNeeded) { 'Repaired; restart needed' } else { 'Repaired' }
    Complete-RtStage -Result $rhNote
}
