@echo off
setlocal EnableExtensions
echo [INFO] steps\08_check_power_disk.cmd - Checks 10-11: power source and free disk space
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\08_check_power_disk.cmd of the modular System Repair Toolkit v2.1.1.
# The same functions are in windows11_repair.cmd and windows_repair_compat.cmd;
# scripts/verify_toolkit.mjs fails the build if they drift apart.

function Test-PowerAndDisk {
    Write-Log '[Check 10/11] Checking the power source...'
    $power = Get-ToolkitPowerSource
    Write-LogOnly "  [Power] $($power.State) via $($power.Source): $($power.Detail)"
    if ($power.State -eq 'OnBattery') {
        $chargeText = if ($power.ChargePercent -ge 0) { " ($($power.ChargePercent)% charged)" } else { '' }
        Write-Log "  [WARN] Running on battery$chargeText."
        $ok = Confirm-RiskyStep -Word 'CONTINUE' -Prompt 'Run the repair on battery power?' -Details @(
            'If the battery runs out while DISM or SFC is writing system files, Windows can be left damaged.',
            'Safer: plug in the charger first.'
        )
        if (-not $ok) {
            Show-RepairNotice -ExitCode 2 -Lines @('[STOPPED] The PC is on battery power.', 'Plug in the charger and run the script again.')
        }
    } elseif ($power.State -eq 'Unknown') {
        Write-Log "  [WARN] Power source unknown: $($power.Detail) Keep the PC plugged in during the repair."
    } else {
        Write-Log "  [PASS] $($power.Detail)"
    }

    Write-Log "[Check 11/11] Checking free space on $env:SystemDrive (5 GB minimum)..."
    $driveLtr = $env:SystemDrive.Substring(0,1)
    $freeGb   = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
    if ($freeGb -ge 5) {
        Write-Log "  [PASS] $freeGb GB free on $env:SystemDrive."
        return
    }

    Write-Log "  [WARN] Only $freeGb GB free on $env:SystemDrive."
    $ok = Confirm-RiskyStep -Word 'REPAIR' -Prompt 'Run DISM component store cleanup to free space?' -Details @(
        'Cleanup (StartComponentCleanup) permanently removes superseded update files.',
        'Updates installed before the cleanup can no longer be uninstalled.'
    )
    if ($ok) {
        [void](Invoke-DismImageOp -Operation 'AnalyzeComponentStore')
        $cln = Invoke-DismImageOp -Operation 'StartComponentCleanup'
        if ($cln.RestartNeeded) { Write-Log '  [INFO] Windows wants a restart to finish the cleanup; it is offered at the end.' }
        $freeGb = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
        Write-Log "  [INFO] $freeGb GB free on $env:SystemDrive after cleanup."
        if ($freeGb -ge 5) { return }
    }
    $cont = Read-TimedYesNo -Prompt "Continue with only $freeGb GB free?" -Label 'Low disk space' -TimeoutSeconds 90 -Default 'N'
    if ($cont -ne 'Y') {
        Show-RepairNotice -ExitCode 2 -Lines @(
            "[STOPPED] Only $freeGb GB free on $env:SystemDrive.",
            "Free at least 5 GB on $env:SystemDrive and run the script again."
        )
    }
}
