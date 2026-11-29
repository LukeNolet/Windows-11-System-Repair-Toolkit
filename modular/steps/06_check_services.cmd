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
Update-RepairProgress -Stage 'Tier 3: Services & Connectivity' -Operation 'Checking servicing services, WSUS policy, and NCSI' -Percent 25
Write-Log '[Check 7/11] Checking required Windows servicing services (Get-Service)...'
foreach ($svcName in @('TrustedInstaller','CryptSvc')) {
    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    $st  = Get-Prop $svc 'StartType' 'Missing'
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
        $st  = Get-Prop $svc 'StartType' 'Missing'
        $ss  = Get-Prop $svc 'Status' 'Missing'
        Write-Log "  [$svcName] StartType=$st Status=$ss"
        if (-not $svc -or $st -eq 'Disabled') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                "[ERROR] Required online servicing service '$svcName' is DISABLED.",
                "Enable '$svcName' in services.msc or attach Windows 11 USB/ISO media."
            )
        }
    }
    $wu = Get-Service -Name 'wuauserv'
    if ($wu.Status -ne 'Running') {
        Write-Log '  [INFO] Starting wuauserv...'
        try { Start-Service -Name 'wuauserv' -ErrorAction Stop } catch {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[ERROR] Failed to start Windows Update service (wuauserv).',
                'Check Event Viewer or attach Windows 11 USB/ISO media for offline repair.'
            )
        }
    }
    Write-Log '  [PASS] Online servicing services enabled and wuauserv is Running.'
}
