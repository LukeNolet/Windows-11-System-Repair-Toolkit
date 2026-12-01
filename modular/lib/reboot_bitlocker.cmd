@echo off
setlocal EnableExtensions
echo [INFO] lib\reboot_bitlocker.cmd - BitLocker PIN Check & Scheduled Reboot
echo [INFO] Reusable CMD/PowerShell 5.0/5.1/7.x subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
function Test-BitLockerPreBootPin {
    $bdeOut = @()
    if (Test-Path -LiteralPath "$env:SystemRoot\System32\manage-bde.exe") {
        $bdeOut = @(& "$env:SystemRoot\System32\manage-bde.exe" -status $env:SystemDrive 2>$null)
        foreach ($bLine in $bdeOut) { Write-LogOnly "  [BitLocker] $bLine" }
    }

    # Tier 1: BitLocker PowerShell module (isolated try/catch for PS 7 & Home SKUs)
    try {
        if (Get-Command -Name 'Get-BitLockerVolume' -ErrorAction SilentlyContinue) {
            $blv = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop
            $pinTypes = @('TpmPin','TpmStartupKey','TpmPinStartupKey','ExternalKey')
            $hasPin = [bool]($blv -and $blv.ProtectionStatus -eq 'On' -and ($blv.KeyProtector | Where-Object { $pinTypes -contains $_.KeyProtectorType }))
            return [PSCustomObject]@{ PinDetected = $hasPin; CheckedVia = 'Get-BitLockerVolume' }
        }
    } catch {}

    # Tier 2: Win32_EncryptableVolume CIM (Home Device Encryption & PS 7 fallback)
    try {
        $encVol = Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' `
            -ClassName 'Win32_EncryptableVolume' -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction SilentlyContinue
        if ($encVol) {
            $hasPin = $false
            if ((Get-Prop $encVol 'ProtectionStatus' 0) -eq 1) {
                $kpRes = Invoke-CimMethod -InputObject $encVol -MethodName 'GetKeyProtectors' -Arguments @{ KeyProtectorType = [uint32]0 } -ErrorAction SilentlyContinue
                $kpIds = @(Get-Prop $kpRes 'VolumeKeyProtectorID' @())
                foreach ($kpId in $kpIds) {
                    $tRes = Invoke-CimMethod -InputObject $encVol -MethodName 'GetKeyProtectorType' -Arguments @{ VolumeKeyProtectorID = "$kpId" } -ErrorAction SilentlyContinue
                    if ((Get-Prop $tRes 'KeyProtectorType' -1) -in @(2,4,5,6)) { $hasPin = $true; break }
                }
            }
            return [PSCustomObject]@{ PinDetected = $hasPin; CheckedVia = 'Win32_EncryptableVolume (CIM)' }
        }
    } catch {}

    # Tier 3: manage-bde.exe text output fallback
    if ($bdeOut.Count -gt 0) {
        $bdeJoined = ($bdeOut -join "`n")
        $hasPin = ($bdeJoined -match 'Protection\s+On' -and $bdeJoined -match 'TPM And PIN|TPM And Startup Key|External Key')
        return [PSCustomObject]@{ PinDetected = $hasPin; CheckedVia = 'manage-bde.exe' }
    }

    return [PSCustomObject]@{ PinDetected = $false; CheckedVia = '' }
}

function Invoke-ScheduledReboot {
    Clear-RepairProgress
    Restore-QuickEdit
    Disable-SleepGuard
    Remove-TempWim

    Write-Log "[Check] Checking BitLocker / Device Encryption pre-boot unlock status on $env:SystemDrive..."
    $bl = Test-BitLockerPreBootPin
    if ($bl.PinDetected) {
        Write-Log "[WARN] BitLocker pre-boot PIN or Startup Key detected on $env:SystemDrive (via $($bl.CheckedVia))."
        Write-Host '[WARN] BitLocker PIN/Key is enabled: this PC will wait for manual unlock at reboot.'
    } elseif ($bl.CheckedVia) {
        Write-Log "  [BitLocker] Pre-boot unlock check: OK (via $($bl.CheckedVia))"
    } else {
        Write-Log '  [BitLocker] BitLocker/Device Encryption provider unavailable or drive unprotected.'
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
    if ($env:TOOLKIT_NON_INTERACTIVE -ne '1') {
        Write-Host ''
        Write-Host 'This window will remain open for 90 seconds before closing...'
        Start-Sleep -Seconds 90
    }
    [Environment]::Exit(0)
}
