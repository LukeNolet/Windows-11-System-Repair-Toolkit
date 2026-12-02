@echo off
setlocal EnableExtensions
echo [INFO] steps\04_check_disk_reboot.cmd - Checks 4-5: NTFS dirty bit and pending restart
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\04_check_disk_reboot.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Test-RtDiskAndReboot {
    Write-RtLog "[Check 4/11] Checking the NTFS dirty bit on $env:SystemDrive..."
    $fsOut = & "$script:SysDir\fsutil.exe" dirty query $env:SystemDrive 2>&1
    Write-RtLogOnly "  [fsutil] $($fsOut -join ' ')"
    $vol      = Get-CimInstance -ClassName Win32_Volume -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction SilentlyContinue
    $dirtyVal = Get-ToolkitSafeProperty $vol 'DirtyBitSet' $null

    if ($null -eq $dirtyVal) {
        Write-RtLog "  [WARN] Win32_Volume did not return DirtyBitSet for $env:SystemDrive. fsutil said: $($fsOut -join ' ')"
        $ans = Read-RtTimedYesNo -Prompt 'The dirty bit could not be confirmed. Continue anyway?' -Label 'Dirty bit unknown' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RtNotice -ExitCode 2 -Lines @(
                "[STOPPED] Could not confirm the file system state of $env:SystemDrive.",
                "Check 'fsutil dirty query $env:SystemDrive' and WMI health, then run the script again."
            )
        }
    } elseif ($dirtyVal -eq $true) {
        Write-RtLog "  [WARN] $env:SystemDrive is marked dirty: the file system needs chkdsk before servicing."
        $ok = Confirm-RtRiskyStep -Word 'CONTINUE' -Prompt "Run DISM and SFC even though $env:SystemDrive needs chkdsk?" -Details @(
            'Servicing a damaged file system can make the damage worse.',
            "Safer: run chkdsk $env:SystemDrive /f, restart, then run this script."
        )
        if (-not $ok) {
            Show-RtNotice -ExitCode 2 -Lines @(
                "[STOPPED] $env:SystemDrive is marked dirty. Repair the file system first.",
                "Run: chkdsk $env:SystemDrive /f   then restart, then run this script again."
            )
        }
    } else {
        Write-RtLog "  [PASS] $env:SystemDrive is clean."
    }

    Write-RtLog '[Check 5/11] Checking for a pending servicing restart...'
    $pending = Get-ToolkitPendingReboot
    if ($pending.PendingFileRenameCount -gt 0) {
        Write-RtLogOnly "  [INFO] PendingFileRenameOperations has $($pending.PendingFileRenameCount) entries (not treated as a pending restart; many installers leave them)."
    }
    if (-not $pending.RebootPending) {
        Write-RtLog '  [PASS] No pending servicing restart.'
        return
    }
    foreach ($reason in $pending.Reasons) { Write-RtLog "  [WARN] Pending restart: $reason" }
    Write-RtLog '  A pending restart can make DISM fail or undo its work. Restarting first is recommended.'
    if (Request-RtRestart -Reason 'A servicing restart is pending') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] A restart is scheduled to finish pending servicing.',
            'Run this script again after the PC restarts.'
        )
    }
    $ans = Read-RtTimedYesNo -Prompt 'Continue without restarting?' -Label 'Pending restart' -TimeoutSeconds 60 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] A servicing restart is pending.',
            'Restart the PC, then run this script again.'
        )
    }
    Write-RtLog '  [INFO] Continuing with a restart pending (your choice).'
}
