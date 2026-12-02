@echo off
setlocal EnableExtensions
echo [INFO] lib\entry.cmd - Dependency check and the host entry Invoke-RtChecks
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module lib\entry.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Test-RtDependencies {
    # Shared dependency check (Toolkit-DependencyCheck). Stops with exit code 1 and an
    # Action line when this PC cannot run the repair. Administrator is required.
    $dep = Test-ToolkitDependencies -ToolName 'System Repair Toolkit' -MinimumBuild 10240 -Admin 'Required' `
        -Commands @('Get-CimInstance') -OptionalCommands @('Get-BitLockerVolume', 'Get-Service') `
        -Programs @('dism.exe', 'sfc.exe', 'reg.exe')
    Write-ToolkitDependencyReport -Result $dep
    if (-not $dep.Ok) {
        Show-RtNotice -ExitCode 1 -Lines @(
            '[STOPPED] This PC cannot run the repair. Follow the Action lines above.',
            'Nothing was changed.'
        )
    }
}

function Invoke-RtChecks {
    # Host entry: the read-only part of the run (dependency check and steps 1 to 3: pre-flight,
    # repair source, services/network/power/disk space) without DISM or SFC. Never ends the
    # process: a stop is returned as ExitCode and Result. The standalone script does not
    # use this function; it runs the same steps inline.
    $script:RtHosted   = $true
    $script:RtStopCode = $null
    $code = 0
    $result = 'Passed'
    $source = $null
    try {
        Test-RtDependencies
        Start-RtStage -Index 1 -Name 'Pre-flight checks'
        Test-RtAdminAndLaunchDir
        Get-RtInstalledOsInfo
        Test-RtRuntimeAndLocks
        Test-RtDiskAndReboot
        Complete-RtStage -Result 'Passed'
        Start-RtStage -Index 2 -Name 'Repair source'
        $source = Resolve-RtSource
        Complete-RtStage -Result $(if ($source.UseLocalMedia) { 'Local media' } else { 'Windows Update' })
        Start-RtStage -Index 3 -Name 'Services, network, power and disk space'
        Test-RtServicingServices -UseLocalMedia $source.UseLocalMedia
        Test-RtWsusAndInternet -UseLocalMedia $source.UseLocalMedia
        Test-RtPowerAndDisk
        Complete-RtStage -Result 'Passed'
    } catch {
        if ($script:RtStopCode -ne $null) {
            $code = [int]$script:RtStopCode
            $result = if ($code -eq 2) { 'Stopped' } else { 'Failed' }
        } else {
            $code = 1
            $result = 'Failed'
            Write-ToolkitError $_ 'Invoke-RtChecks'
        }
    } finally {
        $script:RtHosted = $false
    }
    return [pscustomobject]@{ Tool = 'Repair'; ExitCode = $code; Result = $result; Source = $source }
}
