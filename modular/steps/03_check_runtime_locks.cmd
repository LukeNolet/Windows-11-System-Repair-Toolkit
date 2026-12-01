@echo off
setlocal EnableExtensions
echo [INFO] steps\03_check_runtime_locks.cmd - Checks 2 & 3: WinPE/Safe Mode & Locks
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
# Check 2/11: WinPE / Safe Mode
$osLabel = if ($script:OsFamily) { $script:OsFamily } else { 'Windows' }
Write-Log '[Check 2/11] Checking Windows runtime mode (WinPE/WinRE and Safe Mode)...'
if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\MiniNT') {
    Write-Log '  [FAIL] MiniNT registry key is PRESENT (WinPE/WinRE).'
    Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
        '[ERROR] Windows PE / WinRE environment detected (MiniNT key present).',
        "DISM /Online is not supported in WinPE (Error 50). Boot into normal $osLabel and re-run."
    )
}
if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\SafeBoot\Option') {
    Write-Log '  [FAIL] SafeBoot\Option registry key is PRESENT (Safe Mode).'
    Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
        '[ERROR] Windows Safe Mode detected.',
        "Core servicing services cannot run online repairs in Safe Mode. Boot into normal $osLabel and re-run."
    )
}
Write-Log '  [PASS] Normal Windows runtime environment confirmed.'

# Check 3/11: Active servicing processes (Get-Process)
Write-Log '[Check 3/11] Checking for active dism, sfc, or TiWorker processes...'
if (Get-Process -Name 'dism' -ErrorAction SilentlyContinue) {
    Write-Log '  [FAIL] Another dism.exe process is currently RUNNING.'
    Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
        '[ERROR] Another DISM process is already running.',
        'Wait for the active DISM operation to finish, then re-run.'
    )
}
if (Get-Process -Name 'sfc' -ErrorAction SilentlyContinue) {
    Write-Log '  [FAIL] Another sfc.exe process is currently RUNNING.'
    Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
        '[ERROR] Another SFC process is already running.',
        'Wait for the active SFC scan to finish, then re-run.'
    )
}
if (Get-Process -Name 'TiWorker' -ErrorAction SilentlyContinue) {
    Write-Log '  [WARN] TiWorker.exe (Windows Modules Installer Worker) is currently RUNNING.'
    $ans = Read-TimedYesNo -Prompt 'Continue while TiWorker.exe is running?' -Label 'TiWorker.exe' -TimeoutSeconds 90 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[STOPPED] Aborted while Windows Modules Installer Worker (TiWorker.exe) is active.',
            'Wait for background Windows Update/servicing activity to finish and re-run.'
        )
    }
} else {
    Write-Log '  [PASS] No active dism, sfc, or TiWorker processes found.'
}
