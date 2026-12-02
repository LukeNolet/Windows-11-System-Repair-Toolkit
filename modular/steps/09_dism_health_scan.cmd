@echo off
setlocal EnableExtensions
echo [INFO] steps\09_dism_health_scan.cmd - Steps 4-5: DISM CheckHealth and ScanHealth, repair confirmation
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\09_dism_health_scan.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Invoke-RtHealthScan {
    Start-RtStage -Index 4 -Name 'DISM CheckHealth'
    $chRes = Invoke-RtDismImageOp -Operation 'CheckHealth'
    Complete-RtStage -Result "Component store: $($chRes.ImageHealthState)"

    Wait-RtSkippableSeconds -Seconds 10 -NextStepLabel 'DISM ScanHealth'
    Start-RtStage -Index 5 -Name 'DISM ScanHealth'
    Write-RtLog '  ScanHealth reads the whole component store. It often takes 5 to 20 minutes.'
    $scRes = Invoke-RtDismImageOp -Operation 'ScanHealth'
    Complete-RtStage -Result "Component store: $($scRes.ImageHealthState)"

    if ($scRes.ImageHealthState -eq 'Healthy') {
        Write-RtLog '[PASS] ScanHealth found no component store corruption.'
        $ok = Confirm-RtRiskyStep -Word 'REPAIR' -Prompt 'No corruption was found. Run DISM RestoreHealth and sfc /scannow anyway?' -Details @(
            'Not needed in most cases. SFC can still find damaged files that DISM does not check.',
            'Leave this empty (or wait) to finish now without changing anything.'
        )
        if (-not $ok) {
            Write-RtLog '[DONE] No repairs were needed.'
            return $false
        }
        return $true
    }

    Write-RtLog "[WARN] ScanHealth result: $($scRes.ImageHealthState). A repair is recommended."
    if ($scRes.ImageHealthState -eq 'NonRepairable') {
        Write-RtLog '  [WARN] DISM reports that the component store cannot be repaired. RestoreHealth may still fail;'
        Write-RtLog '         if it does, an in-place repair upgrade (keeps files and apps) is the next step.'
    } elseif ($scRes.ImageHealthState -eq 'Unknown') {
        Write-RtLog '  [INFO] The ScanHealth result text was not recognised; the full DISM output is in the session log.'
    }
    $ok = Confirm-RtRiskyStep -Word 'REPAIR' -Prompt 'Repair Windows now with DISM RestoreHealth and sfc /scannow?' -Details @(
        'DISM replaces damaged component store files; SFC then replaces damaged protected system files.',
        'This changes system files. It usually takes 15 to 60 minutes. Keep the PC plugged in.'
    )
    if (-not $ok) {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] ScanHealth reported '$($scRes.ImageHealthState)' and the repair was not confirmed.",
            'Run the script again and type REPAIR when asked. For unattended runs set TOOLKIT_CONFIRM=REPAIR first.'
        )
    }
    return $true
}
