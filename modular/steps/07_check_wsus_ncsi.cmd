@echo off
setlocal EnableExtensions
echo [INFO] steps\07_check_wsus_ncsi.cmd - Checks 8-9: WSUS policy and internet access
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\07_check_wsus_ncsi.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Test-RtWsusAndInternet {
    param([bool]$UseLocalMedia)
    $osLabel = $script:OsFamily
    if ($UseLocalMedia) {
        Write-RtLog '[Check 8/11] [SKIP] Local media in use; WSUS policy does not apply.'
        Write-RtLog '[Check 9/11] [SKIP] Local media in use; internet check not needed.'
        return
    }

    Write-RtLog '[Check 8/11] Checking WSUS policy (UseWUServer and RepairContentServerSource)...'
    $au    = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -Name 'UseWUServer' -ErrorAction SilentlyContinue
    $srv   = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Servicing' -Name 'RepairContentServerSource' -ErrorAction SilentlyContinue
    $useWu = Get-ToolkitSafeProperty $au 'UseWUServer' 0
    $rcss  = Get-ToolkitSafeProperty $srv 'RepairContentServerSource' 0
    if ($useWu -eq 1 -and $rcss -eq 2) {
        Write-RtLog '  [PASS] WSUS is configured, and RepairContentServerSource=2 lets DISM download repair content from Windows Update.'
    } elseif ($useWu -eq 1) {
        Write-RtLog '  [WARN] WSUS is configured (UseWUServer=1) without RepairContentServerSource=2. DISM may fail with 0x800F081F or 0x800F0954.'
        $ans = Read-RtTimedYesNo -Prompt 'Try the Windows Update repair anyway?' -Label 'WSUS policy' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RtNotice -ExitCode 2 -Lines @(
                '[STOPPED] WSUS policy would likely block the repair download.',
                "Attach matching $osLabel media and run again, or enable the Group Policy 'Specify settings for optional component installation and component repair'."
            )
        }
    } else {
        Write-RtLog '  [PASS] No WSUS redirect.'
    }

    Write-RtLog '[Check 9/11] Checking internet access to Microsoft (NCSI test endpoints)...'
    $ncsiOk      = $false
    $ncsiMatched = ''
    # Invoke-WebRequest in Windows PowerShell 5.1 draws its own progress bar; keep it off the screen.
    $ProgressPreference = 'SilentlyContinue'
    foreach ($ep in @(
        @{ Uri = 'http://www.msftconnecttest.com/connecttest.txt'; Expect = 'Microsoft Connect Test' },
        @{ Uri = 'http://www.msftncsi.com/ncsi.txt';               Expect = 'Microsoft NCSI' }
    )) {
        try {
            $resp = Invoke-WebRequest -Uri $ep.Uri -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            if ($resp.StatusCode -eq 200 -and "$($resp.Content)" -like "*$($ep.Expect)*") {
                $ncsiOk      = $true
                $ncsiMatched = $ep.Uri
                break
            }
        } catch {}
    }
    if ($ncsiOk) {
        Write-RtLog "  [PASS] Reached $ncsiMatched."
        return
    }
    Write-RtLog '  [WARN] Could not reach the Microsoft test endpoints (offline, proxy, or captive portal).'
    $ans = Read-RtTimedYesNo -Prompt 'Continue without confirmed internet access?' -Label 'Internet access' -TimeoutSeconds 90 -Default 'N'
    if ($ans -ne 'Y') {
        Show-RtNotice -ExitCode 2 -Lines @(
            '[STOPPED] No confirmed connection to Microsoft.',
            "Check internet, proxy and firewall access, or attach matching $osLabel media and run again."
        )
    }
}
