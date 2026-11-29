@echo off
setlocal EnableExtensions
echo [INFO] lib\reboot_bitlocker.cmd - BitLocker PIN Check & Scheduled Reboot
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
function Invoke-ScheduledReboot {
    Clear-RepairProgress
    Restore-QuickEdit
    Disable-SleepGuard
    Remove-TempWim

    Write-Log "[Check] Checking BitLocker pre-boot unlock status on $env:SystemDrive..."
    try {
        & "$env:SystemRoot\System32\manage-bde.exe" -status $env:SystemDrive 2>$null | ForEach-Object {
            Write-LogOnly "  [BitLocker] $_"
        }
        $blv = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction SilentlyContinue
        $pinTypes = @('TpmPin','TpmStartupKey','TpmPinStartupKey','ExternalKey')
        if ($blv -and $blv.ProtectionStatus -eq 'On' -and ($blv.KeyProtector | Where-Object { $pinTypes -contains $_.KeyProtectorType })) {
            Write-Log "[WARN] BitLocker pre-boot PIN or Startup Key detected on $env:SystemDrive."
            Write-Host '[WARN] BitLocker PIN/Key is enabled: this PC will wait for manual unlock at reboot.'
        } else {
            Write-Log '  [BitLocker] Pre-boot unlock check: OK'
        }
    } catch {
        Write-Log '  [BitLocker] BitLocker module unavailable or drive unprotected.'
    }

    Write-Log '[Running] shutdown.exe /r /t 120 /d p:2:2'
    & "$env:SystemRoot\System32\shutdown.exe" /r /t 120 /d p:2:2 /c "Windows repair script requires a restart. Save all open work immediately."
    $rc = $LASTEXITCODE
    if ($rc -ne 0) {
        Write-Log "[ERROR] shutdown.exe failed with code $rc."
        Show-RepairNotice -IsElevated -ExitCode $rc -Lines @(
            "[ERROR] Could not schedule automatic restart (Code: $rc).",
            'Please restart your PC manually to complete repairs.'
        )
    }

    Write-Host ''
    Write-Log 'Restart scheduled in 2 minutes (open applications will be closed automatically).'
    Write-Log 'To abort the restart, press Win+R or open Command Prompt and run: shutdown /a'
    if ($script:SessionLog) { Write-Log "[INFO] Full session log saved to: $($script:SessionLog)" }
    Write-Host ''
    Write-Host 'This window will remain open for 90 seconds before closing...'
    Start-Sleep -Seconds 90
    [Environment]::Exit(0)
}
