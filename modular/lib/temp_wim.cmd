@echo off
setlocal EnableExtensions
echo [INFO] lib\temp_wim.cmd - Temp Split-WIM Cleanup Helper
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
$script:TempWim = $null

function Remove-TempWim {
    if ($script:TempWim -and (Test-Path -LiteralPath $script:TempWim)) {
        Remove-Item -LiteralPath $script:TempWim -Force -ErrorAction SilentlyContinue
        Write-Log "[Cleanup] Removed temporary exported WIM: $($script:TempWim)"
        $script:TempWim = $null
    }
}
