@echo off
setlocal EnableExtensions
echo [INFO] steps\08_check_power_disk.cmd - Checks 10-11: power source and free disk space
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\08_check_power_disk.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Test-RtPowerAndDisk {
    Write-RtLog '[Check 10/11] Checking the power source...'
    $power = Get-ToolkitPowerSource
    Write-RtLogOnly "  [Power] $($power.State) via $($power.Source): $($power.Detail)"
    if ($power.State -eq 'OnBattery') {
        $chargeText = if ($power.ChargePercent -ge 0) { " ($($power.ChargePercent)% charged)" } else { '' }
        Write-RtLog "  [WARN] Running on battery$chargeText."
        $ok = Confirm-RtRiskyStep -Word 'CONTINUE' -Prompt 'Run the repair on battery power?' -Details @(
            'If the battery runs out while DISM or SFC is writing system files, Windows can be left damaged.',
            'Safer: plug in the charger first.'
        )
        if (-not $ok) {
            Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] The PC is on battery power.', 'Plug in the charger and run the script again.')
        }
    } elseif ($power.State -eq 'Unknown') {
        Write-RtLog "  [WARN] Power source unknown: $($power.Detail) Keep the PC plugged in during the repair."
    } else {
        Write-RtLog "  [PASS] $($power.Detail)"
    }

    Write-RtLog "[Check 11/11] Checking free space on $env:SystemDrive (5 GB minimum)..."
    $driveLtr = $env:SystemDrive.Substring(0,1)
    $freeGb   = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
    if ($freeGb -ge 5) {
        Write-RtLog "  [PASS] $freeGb GB free on $env:SystemDrive."
        return
    }

    Write-RtLog "  [WARN] Only $freeGb GB free on $env:SystemDrive."
    $ok = Confirm-RtRiskyStep -Word 'REPAIR' -Prompt 'Run DISM component store cleanup to free space?' -Details @(
        'Cleanup (StartComponentCleanup) permanently removes superseded update files.',
        'Updates installed before the cleanup can no longer be uninstalled.'
    )
    if ($ok) {
        [void](Invoke-RtDismImageOp -Operation 'AnalyzeComponentStore')
        $cln = Invoke-RtDismImageOp -Operation 'StartComponentCleanup'
        if ($cln.RestartNeeded) { Write-RtLog '  [INFO] Windows wants a restart to finish the cleanup; it is offered at the end.' }
        $freeGb = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
        Write-RtLog "  [INFO] $freeGb GB free on $env:SystemDrive after cleanup."
        if ($freeGb -ge 5) { return }
    }
    $cont = Read-RtTimedYesNo -Prompt "Continue with only $freeGb GB free?" -Label 'Low disk space' -TimeoutSeconds 90 -Default 'N'
    if ($cont -ne 'Y') {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] Only $freeGb GB free on $env:SystemDrive.",
            "Free at least 5 GB on $env:SystemDrive and run the script again."
        )
    }
}
