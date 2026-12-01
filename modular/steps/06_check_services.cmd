@echo off
setlocal EnableExtensions
echo [INFO] steps\06_check_services.cmd - Check 7: Windows Servicing Services
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
# ------------------------------------------------------------------------
# TIER 3: SERVICING SERVICES & ONLINE-ONLY CHECKS
# ------------------------------------------------------------------------
function Get-ServiceStartTypeCompat {
    param($ServiceObj, [Parameter(Mandatory)][string]$ServiceName)
    $st = Get-Prop $ServiceObj 'StartType' ''
    if ("$st" -ne '') { return "$st" }
    # Fallback for Windows 10 1507 / .NET Framework 4.6.0 (ServiceController.StartType added in .NET 4.6.1)
    $regSvc = Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Services\$ServiceName" -Name 'Start' -ErrorAction SilentlyContinue
    $startVal = Get-Prop $regSvc 'Start' $null
    if ($null -ne $startVal) {
        switch ([int]$startVal) {
            0 { return 'Boot' }
            1 { return 'System' }
            2 { return 'Automatic' }
            3 { return 'Manual' }
            4 { return 'Disabled' }
        }
    }
    $cimSvc = Get-CimInstance -ClassName Win32_Service -Filter "Name='$ServiceName'" -ErrorAction SilentlyContinue
    $cimMode = "$(Get-Prop $cimSvc 'StartMode' '')"
    if ($cimMode) { return $cimMode }
    return 'Missing'
}

$osLabel = if ($script:OsFamily) { $script:OsFamily } else { 'Windows' }
Update-RepairProgress -Stage 'Tier 3: Services & Connectivity' -Operation 'Checking servicing services, WSUS policy, and NCSI' -Percent 25
Write-Log '[Check 7/11] Checking required Windows servicing services (Get-Service + Registry/CIM fallback)...'
foreach ($svcName in @('TrustedInstaller','CryptSvc')) {
    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    $st  = Get-ServiceStartTypeCompat -ServiceObj $svc -ServiceName $svcName
    $ss  = Get-Prop $svc 'Status' 'Missing'
    Write-Log "  [$svcName] StartType=$st Status=$ss"
    if (-not $svc -or $st -eq 'Disabled') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            "[ERROR] Required servicing service '$svcName' is DISABLED or missing.",
            "Enable '$svcName' in services.msc before running repairs."
        )
    }
}

if ($useLocalMedia) {
    Write-Log '  [PASS] Core local servicing services enabled.'
} else {
    foreach ($svcName in @('wuauserv','BITS')) {
        $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        $st  = Get-ServiceStartTypeCompat -ServiceObj $svc -ServiceName $svcName
        $ss  = Get-Prop $svc 'Status' 'Missing'
        Write-Log "  [$svcName] StartType=$st Status=$ss"
        if (-not $svc -or $st -eq 'Disabled') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                "[ERROR] Required online servicing service '$svcName' is DISABLED.",
                "Enable '$svcName' in services.msc or attach matching $osLabel USB/ISO media."
            )
        }
    }
    $wu = Get-Service -Name 'wuauserv'
    if ($wu.Status -ne 'Running') {
        Write-Log '  [INFO] Starting wuauserv...'
        try { Start-Service -Name 'wuauserv' -ErrorAction Stop } catch {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[ERROR] Failed to start Windows Update service (wuauserv).',
                "Check Event Viewer or attach matching $osLabel USB/ISO media for offline repair."
            )
        }
    }
    Write-Log '  [PASS] Online servicing services enabled and wuauserv is Running.'
}
