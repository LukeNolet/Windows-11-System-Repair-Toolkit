@echo off
setlocal EnableExtensions
echo [INFO] steps\07_check_wsus_ncsi.cmd - Checks 8 & 9: WSUS Policy & NCSI Probe
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
if ($useLocalMedia) {
    Write-Log '[Check 8/11] [SKIP] Local USB/ISO mode active (/LimitAccess) - WSUS check skipped.'
    Write-Log '[Check 9/11] [SKIP] Local USB/ISO mode active (/LimitAccess) - NCSI connectivity check skipped.'
} else {
    # Check 8/11: WSUS policy & Servicing RepairContentServerSource override
    Write-Log '[Check 8/11] Checking WSUS policy redirect (UseWUServer & RepairContentServerSource)...'
    $au  = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -Name 'UseWUServer' -ErrorAction SilentlyContinue
    $srv = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Servicing' -Name 'RepairContentServerSource' -ErrorAction SilentlyContinue
    $useWu = (Get-Prop $au 'UseWUServer' 0)
    $rcss  = (Get-Prop $srv 'RepairContentServerSource' 0)
    if ($useWu -eq 1 -and $rcss -eq 2) {
        Write-Log '  [PASS] WSUS policy (UseWUServer=1) is active, but RepairContentServerSource=2 permits direct Windows Update repair content.'
    } elseif ($useWu -eq 1) {
        Write-Log '  [WARN] WSUS policy (UseWUServer=1) detected without RepairContentServerSource=2; DISM /RestoreHealth may fail with 0x800f081f or 0x800f0954.'
        $ans = Read-TimedYesNo -Prompt 'Continue despite WSUS policy?' -Label 'WSUS Policy' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[STOPPED] Aborted due to WSUS policy redirect (UseWUServer=1).',
                'Attach matching Windows 11 USB/ISO media and re-run, or enable RepairContentServerSource=2 in Group Policy.'
            )
        }
    } else {
        Write-Log '  [PASS] No WSUS policy redirect (UseWUServer=1) detected.'
    }

    # Check 9/11: NCSI HTTP connectivity (-UseBasicParsing avoids PS 5.1 IE engine!)
    Write-Log '[Check 9/11] Checking Microsoft NCSI connectivity (http://www.msftconnecttest.com/connecttest.txt)...'
    $ncsiOk = $false
    try {
        $resp = Invoke-WebRequest -Uri 'http://www.msftconnecttest.com/connecttest.txt' -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
        if ($resp.StatusCode -eq 200 -and $resp.Content -like '*Microsoft Connect Test*') { $ncsiOk = $true }
    } catch {}
    if (-not $ncsiOk) {
        Write-Log '  [WARN] Cannot reach Microsoft NCSI endpoint (offline or captive portal).'
        $ans = Read-TimedYesNo -Prompt 'Continue without verified Microsoft connectivity?' -Label 'NCSI Connectivity' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[STOPPED] Aborted due to no connectivity to Microsoft servers.',
                'Verify internet/firewall access or attach Windows 11 USB/ISO media.'
            )
        }
    } else {
        Write-Log '  [PASS] Microsoft NCSI connectivity verified ("Microsoft Connect Test" received).'
    }
}
