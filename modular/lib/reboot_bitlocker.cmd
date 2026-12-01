@echo off
setlocal EnableExtensions
echo [INFO] lib\reboot_bitlocker.cmd - Confirmed restart with BitLocker PIN warning
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\reboot_bitlocker.cmd of the modular System Repair Toolkit v2.2.0.
# The same functions are in windows11_repair.cmd and windows_repair_compat.cmd;
# scripts/verify_toolkit.mjs fails the build if they drift apart.

function Request-Restart {
    param([Parameter(Mandatory)][string]$Reason)
    $ok = Confirm-RiskyStep -Word 'RESTART' -Prompt "$Reason. Restart this PC in 2 minutes?" -Details @(
        'Open programs will be closed. Save your work first.',
        'You can cancel the countdown with: shutdown /a'
    )
    if (-not $ok) {
        Write-Log '  [SKIP] No restart scheduled.'
        return $false
    }

    $bl = Get-ToolkitBitLockerState -MountPoint $env:SystemDrive
    if ($bl.ProtectionOn -eq $true -and $bl.RequiresBootInput) {
        Write-Log "[WARN] BitLocker on $env:SystemDrive asks for a PIN, startup key or passphrase at boot ($($bl.KeyProtectors -join ', ')). Someone must unlock the PC at restart."
    } elseif ($bl.Found) {
        Write-Log "  [BitLocker] $env:SystemDrive protection $($bl.Protection); no pre-boot PIN or startup key (checked with $($bl.Source))."
    } else {
        Write-Log '  [BitLocker] BitLocker / Device Encryption is not available or the drive is not protected.'
    }

    Write-Log '[Running] shutdown.exe /r /t 120 /d p:2:2'
    & "$script:SysDir\shutdown.exe" /r /t 120 /d p:2:2 /c 'Windows repair script: restart to finish servicing. Save your work now.'
    $rc = $LASTEXITCODE
    if ($rc -eq 1190) {
        # ERROR_SHUTDOWN_IS_SCHEDULED: a restart or shutdown is already counting down.
        Write-Log '[WARN] A restart or shutdown is already scheduled on this PC (code 1190); no second one was added.'
        Write-Log '       Let it run, or cancel it with: shutdown /a'
        return $true
    }
    if ($rc -ne 0) {
        Write-Log "[ERROR] shutdown.exe failed with code $rc. Restart the PC yourself to finish."
        return $false
    }
    Write-Log 'Restart scheduled in 2 minutes. To cancel it, run: shutdown /a'
    return $true
}
