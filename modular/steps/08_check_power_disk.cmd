@echo off
setlocal EnableExtensions
echo [INFO] steps\08_check_power_disk.cmd - Checks 10 & 11: AC Power & Disk Space
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
# ------------------------------------------------------------------------
# TIER 4: POWER SOURCE & FREE DISK SPACE
# ------------------------------------------------------------------------
Update-RepairProgress -Stage 'Tier 4: Power & Disk Space' -Operation 'Checking AC power and system drive free space' -Percent 35
Write-Log '[Check 10/11] Checking power source (Get-CimInstance Win32_Battery)...'
$bats = @(Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue)
$onBattery = $false
$batStates = @($bats | ForEach-Object { Get-Prop $_ 'BatteryStatus' $null } | Where-Object { $null -ne $_ })
$hasAcOrCharging = [bool]($batStates | Where-Object { $_ -in @(2,6,7,8,9) })
$hasDischarging  = [bool]($batStates | Where-Object { $_ -in @(1,4,5) })
if ($batStates.Count -gt 0 -and -not $hasAcOrCharging -and $hasDischarging) {
    $onBattery = $true
    Write-Log "  [WARN] System is running on battery power (BatteryStatus: $($batStates -join ','))."
    $ans = Read-TimedYesNo -Prompt 'Continue on battery power anyway?' -Label 'Battery Power' -TimeoutSeconds 90 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            '[STOPPED] Aborted because device is running on battery power.',
            'Connect AC power and re-run.'
        )
    }
} else {
    Write-Log '  [PASS] AC power connected or desktop system.'
}

Write-Log "[Check 11/11] Checking free disk space on $env:SystemDrive (minimum 5 GB recommended)..."
$driveLtr = $env:SystemDrive.Substring(0,1)
$freeGb   = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
if ($freeGb -lt 5) {
    Write-Log "  [WARN] Low disk space on $env:SystemDrive ($freeGb GB free)."
    $ans = Read-TimedYesNo -Prompt 'Run DISM component store analysis and cleanup now and continue?' -Label 'Low-Disk Cleanup' -TimeoutSeconds 90 -Default 'N'
    if ($ans -eq 'Y') {
        Write-Log '  [Running] dism.exe /Online /Cleanup-Image /AnalyzeComponentStore'
        & "$env:SystemRoot\System32\dism.exe" /Online /Cleanup-Image /AnalyzeComponentStore
        if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
        Write-Log '  [Running] Invoke-DismImageOp -Operation StartComponentCleanup'
        $cln = Invoke-DismImageOp -Operation 'StartComponentCleanup'
        if ($cln.RestartNeeded) { Invoke-ScheduledReboot }
        $freeGb = [int][Math]::Floor((Get-PSDrive -Name $driveLtr -PSProvider FileSystem).Free / 1GB)
        Write-Log "  [PASS] Cleanup complete. Free space on $env:SystemDrive is now $freeGb GB."
    } elseif ($ans -eq 'N') {
        $cont = Read-TimedYesNo -Prompt 'Continue with DISM/SFC without running cleanup?' -Label 'Low-Disk Continue' -TimeoutSeconds 90 -Default 'N'
        if ($cont -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                "[STOPPED] Aborted due to low disk space ($freeGb GB free on $env:SystemDrive).",
                "Free up at least 5 GB on $env:SystemDrive and re-run."
            )
        }
    } else {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @('[STOPPED] Cancelled during low disk space check.')
    }
} else {
    Write-Log "  [PASS] Free disk space on $env:SystemDrive is $freeGb GB (>= 5 GB threshold)."
}
