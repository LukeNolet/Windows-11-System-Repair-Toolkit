@echo off
setlocal EnableExtensions
echo [INFO] steps\06_check_services.cmd - Check 7: servicing services
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\06_check_services.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Get-RtServiceStartTypeCompat {
    param($ServiceObj, [Parameter(Mandatory)][string]$ServiceName)
    $st = Get-ToolkitSafeProperty $ServiceObj 'StartType' ''
    if ("$st" -ne '') { return "$st" }
    # Windows 10 1507 ships .NET Framework 4.6.0; ServiceController.StartType arrived in 4.6.1.
    $regSvc   = Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Services\$ServiceName" -Name 'Start' -ErrorAction SilentlyContinue
    $startVal = Get-ToolkitSafeProperty $regSvc 'Start' $null
    if ($null -ne $startVal) {
        switch ([int]$startVal) {
            0 { return 'Boot' }
            1 { return 'System' }
            2 { return 'Automatic' }
            3 { return 'Manual' }
            4 { return 'Disabled' }
        }
    }
    $cimSvc  = Get-CimInstance -ClassName Win32_Service -Filter "Name='$ServiceName'" -ErrorAction SilentlyContinue
    $cimMode = "$(Get-ToolkitSafeProperty $cimSvc 'StartMode' '')"
    if ($cimMode) { return $cimMode }
    return 'Missing'
}

function Test-RtServicingServices {
    param([bool]$UseLocalMedia)
    $osLabel = $script:OsFamily
    Write-RtLog '[Check 7/11] Checking the servicing services...'
    $svcNames = @('TrustedInstaller', 'CryptSvc')
    if (-not $UseLocalMedia) { $svcNames += @('wuauserv', 'BITS') }
    foreach ($svcName in $svcNames) {
        $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        $st  = Get-RtServiceStartTypeCompat -ServiceObj $svc -ServiceName $svcName
        $ss  = Get-ToolkitSafeProperty $svc 'Status' 'Missing'
        Write-RtLog "  [$svcName] StartType=$st Status=$ss"
        if (-not $svc -or $st -eq 'Disabled') {
            Show-RtNotice -ExitCode 2 -Lines @(
                "[STOPPED] The service '$svcName' is disabled or missing.",
                "Set '$svcName' back to its default start type in services.msc, or attach matching $osLabel media.",
                'Then run this script again.'
            )
        }
    }
    if ($UseLocalMedia) {
        Write-RtLog '  [PASS] Servicing services are enabled.'
        return
    }
    if ((Get-Service -Name 'wuauserv').Status -ne 'Running') {
        Write-RtLog '  [INFO] Starting the Windows Update service (wuauserv)...'
        try { Start-Service -Name 'wuauserv' -ErrorAction Stop } catch {
            Show-RtNotice -ExitCode 2 -Lines @(
                '[STOPPED] The Windows Update service (wuauserv) would not start.',
                "Check Event Viewer (System log), or attach matching $osLabel media and run again."
            )
        }
    }
    Write-RtLog '  [PASS] Servicing services are enabled and Windows Update is running.'
}
