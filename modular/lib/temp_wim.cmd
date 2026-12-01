@echo off
setlocal EnableExtensions
echo [INFO] lib\temp_wim.cmd - Temporary split image cleanup
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\temp_wim.cmd of the modular System Repair Toolkit v2.1.0.
# The same functions are in windows11_repair.cmd and windows_repair_compat.cmd;
# scripts/verify_toolkit.mjs fails the build if they drift apart.

function Remove-TempWim {
    if (-not ($script:TempWim -and (Test-Path -LiteralPath $script:TempWim))) { return }
    Remove-Item -LiteralPath $script:TempWim -Force -ErrorAction SilentlyContinue
    Write-Log "[Cleanup] Removed the temporary image $($script:TempWim)"
    $script:TempWim = $null
}
