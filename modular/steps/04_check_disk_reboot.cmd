@echo off
setlocal EnableExtensions
echo [INFO] steps\04_check_disk_reboot.cmd - Checks 4 & 5: NTFS Dirty Bit & Reboot
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
# Check 4/11: Locale-independent NTFS dirty bit (Win32_Volume.DirtyBitSet)
Write-Log "[Check 4/11] Checking NTFS dirty bit on $env:SystemDrive (Win32_Volume.DirtyBitSet)..."
$fsOut = & "$env:SystemRoot\System32\fsutil.exe" dirty query $env:SystemDrive 2>&1
Write-LogOnly "  [fsutil] $($fsOut -join ' ')"
$vol = Get-CimInstance -ClassName Win32_Volume -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction SilentlyContinue
$dirtyVal = Get-Prop $vol 'DirtyBitSet' $null
$isDirty  = ($dirtyVal -eq $true)
Write-Log "  [Result] Win32_Volume.DirtyBitSet = $(if ($null -eq $dirtyVal) { '(unverified/null)' } else { $dirtyVal })"
if ($null -eq $dirtyVal) {
    Write-Log "  [WARN] Could not verify NTFS dirty bit on $env:SystemDrive via CIM (Win32_Volume returned null); review fsutil output in session log."
    $ans = Read-TimedYesNo -Prompt 'NTFS dirty bit could not be verified via CIM. Continue anyway?' -Label 'NTFS Dirty Bit Unverified' -TimeoutSeconds 90 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[WARNING] Could not verify NTFS volume health via Win32_Volume.DirtyBitSet.',
            "Inspect fsutil dirty query $env:SystemDrive output in the session log or verify WMI health before retrying."
        )
    }
} elseif ($isDirty) {
    Write-Log "  [WARN] Drive $env:SystemDrive is flagged as DIRTY."
    $ans = Read-TimedYesNo -Prompt 'Continue with DISM/SFC anyway?' -Label 'NTFS Dirty Bit' -TimeoutSeconds 120 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[WARNING] Manual action by a technician is recommended.',
            "Drive $env:SystemDrive is flagged as DIRTY. Do not run DISM/SFC until disk errors are resolved.",
            "Recommended command to run manually: chkdsk $env:SystemDrive /f"
        )
    }
} else {
    Write-Log "  [PASS] Volume $env:SystemDrive is clean (DirtyBitSet = False)."
}

# Check 5/11: Pending servicing reboots
Write-Log '[Check 5/11] Checking for pending servicing reboots (CBS, WU, pending.xml)...'
$rebootPending = (
    (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or
    (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootInProgress') -or
    (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\PackagesPending') -or
    (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or
    (Test-Path -LiteralPath "$env:SystemRoot\WinSxS\pending.xml")
)
if ($rebootPending) {
    Write-Log '  [WARN] Pending servicing reboot or incomplete transaction detected.'
    $ans = Read-TimedYesNo -Prompt 'Schedule a reboot in 2 minutes? (closes open apps)' -Label 'Pending Reboot' -TimeoutSeconds 30 -Default 'Y'
    if ($ans -eq 'Y') { Invoke-ScheduledReboot }
    if ($ans -eq 'CANCEL') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[STOPPED] Cancelled by user during pending reboot check.',
            'Reboot your PC and re-run when ready.'
        )
    }
    Write-Log '  [INFO] Continuing despite pending reboot per user selection.'
} else {
    Write-Log '  [PASS] No pending servicing reboot detected.'
}
