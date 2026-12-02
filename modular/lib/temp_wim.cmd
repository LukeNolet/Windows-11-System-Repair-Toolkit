@echo off
setlocal EnableExtensions
echo [INFO] lib\temp_wim.cmd - Temporary split image cleanup
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\temp_wim.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Remove-RtTempWim {
    if (-not $script:TempWim) { return }
    if (-not (Test-Path -LiteralPath $script:TempWim)) { $script:TempWim = $null; return }
    Remove-Item -LiteralPath $script:TempWim -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $script:TempWim) {
        Write-RtLog "[WARN] Could not remove the temporary image $($script:TempWim) (still in use?). Delete it by hand after DISM has finished."
    } else {
        Write-RtLog "[Cleanup] Removed the temporary image $($script:TempWim)"
    }
    $script:TempWim = $null
}
