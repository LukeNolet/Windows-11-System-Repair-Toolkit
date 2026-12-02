@echo off
setlocal EnableExtensions
echo [INFO] steps\03_check_runtime_locks.cmd - Checks 2-3: Windows PE, Safe Mode and running servicing tools
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\03_check_runtime_locks.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Test-RtRuntimeAndLocks {
    $osLabel = $script:OsFamily
    Write-RtLog '[Check 2/11] Checking for Windows PE / WinRE and Safe Mode...'
    if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\MiniNT') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] Windows PE / WinRE detected (MiniNT key present).',
            "DISM /Online does not work here (error 50). Boot into normal $osLabel and run it again."
        )
    }
    if (Test-Path -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\SafeBoot\Option') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] Safe Mode detected.',
            "Windows cannot be repaired online in Safe Mode. Boot into normal $osLabel and run it again."
        )
    }
    Write-RtLog '  [PASS] Normal Windows session.'

    Write-RtLog '[Check 3/11] Checking for DISM, SFC or TiWorker already running...'
    if (Get-Process -Name 'dism' -ErrorAction SilentlyContinue) {
        Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Another DISM process is running.', 'Wait for it to finish, then run this script again.')
    }
    if (Get-Process -Name 'sfc' -ErrorAction SilentlyContinue) {
        Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Another SFC scan is running.', 'Wait for it to finish, then run this script again.')
    }
    if (-not (Get-Process -Name 'TiWorker' -ErrorAction SilentlyContinue)) {
        Write-RtLog '  [PASS] No DISM, SFC or TiWorker process running.'
        return
    }
    Write-RtLog '  [WARN] TiWorker.exe (Windows Modules Installer Worker) is running; Windows Update may be installing something.'
    $ok = Confirm-RtRiskyStep -Word 'CONTINUE' -Prompt 'Run the repair while Windows servicing is busy?' -Details @(
        'DISM and Windows Update both lock the component store. Running both can make DISM fail.',
        'Safer: let Windows Update finish, restart if it asks, then run this script.'
    )
    if (-not $ok) {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] Windows Modules Installer Worker (TiWorker.exe) is busy.',
            'Let Windows Update finish (and restart if it asks), then run this script again.'
        )
    }
}
