<#
.SYNOPSIS
    Read-only behaviour tests for the three editions of the System Repair Toolkit.
.DESCRIPTION
    For each edition (windows11_repair.cmd, windows_repair_compat.cmd, modular\) this
    script starts a fresh PowerShell process with the same engine, loads the edition's
    functions and session state WITHOUT running the repair, and checks:
      - every repair function is defined
      - typed confirmation never passes in a non-interactive run unless TOOLKIT_CONFIRM
        holds exactly that word, and timed prompts return their default
      - Invoke-RtNativeTool returns the exit code and the output lines of a native program
      - installed Windows edition, build and free memory are read (registry, CIM)
      - service start type, BitLocker check and run summary work
      - DISM CheckHealth (read-only) runs and its result is parsed, when elevated, also
        from 32-bit PowerShell (dism.exe is reached through Sysnative)
      - SFC results are read from the [SR] lines in CBS.log (sample file, any language)
      - folder and script permissions that let standard users change the script are found
      - the temporary split-image file is removed, and a file that cannot go is reported
      - Show-RtNotice ends the process with the exit code it was given
    Nothing on the PC is changed: no repair, no cleanup, no restart.
    Run on Windows PowerShell 5.1 (64-bit and 32-bit) and PowerShell 7.
    Exit code 0 = all passed, 1 = at least one failure.
#>
param(
    [ValidateSet('', 'windows11_repair.cmd', 'windows_repair_compat.cmd', 'modular')]
    [string]$Edition = ''
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot

if ($Edition -eq '') {
    $psExe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
    $bits = if ([Environment]::Is64BitProcess) { '64-bit' } else { '32-bit' }
    Write-Host "Engine: PowerShell $($PSVersionTable.PSVersion) $bits ($psExe)"
    $failed = 0
    foreach ($ed in @('windows11_repair.cmd', 'windows_repair_compat.cmd', 'modular')) {
        Write-Host ''
        Write-Host "=== $ed ===" -ForegroundColor Cyan
        & $psExe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Edition $ed
        $rc = $LASTEXITCODE
        if ($rc -eq 2) {
            Write-Host "[PASS] $ed`: Show-RtNotice ended the process with exit code 2" -ForegroundColor Green
        } else {
            Write-Host "[FAIL] $ed`: expected exit code 2 from the final Show-RtNotice test, got $rc" -ForegroundColor Red
            $failed++
        }
    }
    Write-Host ''
    if ($failed -gt 0) { Write-Host "$failed edition(s) failed." -ForegroundColor Red; exit 1 }
    Write-Host 'All editions passed.' -ForegroundColor Green
    exit 0
}

# ---------------------------------------------------------------------------
# Child process: load one edition without running it
# ---------------------------------------------------------------------------
$work = Join-Path ([IO.Path]::GetTempPath()) ('repair_toolkit_test_' + [Guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $work)

$cmdFile = if ($Edition -eq 'modular') { Join-Path $repoRoot 'modular\windows11_repair.cmd' } else { Join-Path $repoRoot $Edition }
$env:SCRIPT_PATH = $cmdFile
# Modules load from the real folder; logs and notices go to the temp folder afterwards.
$env:SCRIPT_DIR = [IO.Path]::GetDirectoryName($cmdFile) + '\'
$env:TOOL_NAME = "Test $Edition"
$env:TOOL_VERSION = '0.0.0'
$env:TOOL_TITLE = "Test $Edition"
$env:TOOLKIT_PS_ENGINE = 'test'
$env:TOOLKIT_NONINTERACTIVE = '1'
$env:TOOLKIT_NO_LOG = '0'
$env:TOOLKIT_CONFIRM = $null
$env:WRAP_TARGET = $null

$lines = [IO.File]::ReadAllLines($cmdFile, [Text.Encoding]::ASCII)
$idx = [Array]::IndexOf($lines, '#===PS1_START===')
if ($idx -lt 0) { Write-Host "[FAIL] payload marker missing in $cmdFile"; exit 1 }
$payload = ($lines[($idx + 1)..($lines.Length - 1)] -join "`r`n")
$cut = $payload.IndexOf('# Wrapper mode')
if ($cut -lt 0) { Write-Host '[FAIL] "# Wrapper mode" marker missing'; exit 1 }
# Keep everything before the wrapper section: components, functions, session state.
$setup = $payload.Substring(0, $payload.LastIndexOf("`n", $cut))
. ([ScriptBlock]::Create($setup))
$script:ScriptDir = $work

$script:Failures = 0
function Assert-That {
    param([bool]$Condition, [string]$Name)
    if ($Condition) {
        Microsoft.PowerShell.Utility\Write-Host "[PASS] $Name" -ForegroundColor Green
    } else {
        Microsoft.PowerShell.Utility\Write-Host "[FAIL] $Name" -ForegroundColor Red
        $script:Failures++
    }
}

try {
    # 1. Functions
    $expected = @(
        'Write-RtLog', 'Write-RtLogOnly', 'Test-RtIsReparsePoint', 'Initialize-RtSessionLog',
        'Start-RtStage', 'Complete-RtStage', 'Write-RtSummary', 'Invoke-RtNativeTool',
        'Clear-RtConsoleKeyBuffer', 'Read-RtTimedYesNo', 'Read-RtTimedIndex', 'Wait-RtSkippableSeconds', 'Confirm-RtRiskyStep',
        'Show-RtNotice', 'Invoke-RtDismFailure', 'Invoke-RtDismImageOp', 'Get-RtWindowsImageCompat', 'Remove-RtTempWim',
        'Request-RtRestart', 'Invoke-RtWrapTarget',
        'Test-RtAdminAndLaunchDir', 'Get-RtInstalledOsInfo', 'Test-RtRuntimeAndLocks', 'Test-RtDiskAndReboot',
        'Find-RtLocalMediaCandidate', 'Resolve-RtSource', 'Get-RtServiceStartTypeCompat', 'Test-RtServicingServices',
        'Test-RtWsusAndInternet', 'Test-RtPowerAndDisk', 'Invoke-RtHealthScan', 'Invoke-RtRestoreHealth', 'Invoke-RtSfcScan',
        'Complete-RtRun', 'Get-RtUserWritableReason', 'Get-RtSfcCbsSummary', 'Test-RtDependencies', 'Invoke-RtChecks',
        'Initialize-ToolkitLog', 'Write-ToolkitDebugOnly', 'Test-ToolkitDependencies', 'Write-ToolkitDependencyReport',
        'Read-ToolkitTypedConfirmation', 'Start-ToolkitActivity', 'Invoke-ToolkitProcessWithActivity',
        'Enter-ToolkitSessionGuards', 'Exit-ToolkitSessionGuards', 'Test-ToolkitFreeMemory', 'Wait-ToolkitExitKey',
        'Get-ToolkitSafeProperty', 'Test-ToolkitAdministrator', 'Get-ToolkitOsInfo', 'Get-ToolkitPendingReboot',
        'Get-ToolkitPowerSource', 'Get-ToolkitBitLockerState'
    )
    $missing = @($expected | Where-Object { -not (Get-Command -Name $_ -CommandType Function -ErrorAction SilentlyContinue) })
    Assert-That ($missing.Count -eq 0) "all $($expected.Count) functions defined$(if ($missing.Count) { ' (missing: ' + ($missing -join ', ') + ')' })"

    # 2. Typed confirmation and timed prompts in a non-interactive run
    $env:TOOLKIT_CONFIRM = $null
    Assert-That (-not (Confirm-RtRiskyStep -Word 'REPAIR' -Prompt 'Test repair')) 'REPAIR is refused without TOOLKIT_CONFIRM'
    $env:TOOLKIT_CONFIRM = 'RESTART'
    Assert-That (-not (Confirm-RtRiskyStep -Word 'REPAIR' -Prompt 'Test repair')) 'REPAIR is refused when TOOLKIT_CONFIRM holds another word'
    $env:TOOLKIT_CONFIRM = 'REPAIR'
    Assert-That (Confirm-RtRiskyStep -Word 'REPAIR' -Prompt 'Test repair') 'REPAIR passes when TOOLKIT_CONFIRM=REPAIR'
    $env:TOOLKIT_CONFIRM = $null
    Assert-That (-not (Request-RtRestart -Reason 'Test')) 'Request-RtRestart schedules nothing without RESTART'
    Assert-That ((Read-RtTimedYesNo -Prompt 'Test' -Label 'Test' -Default 'N') -eq 'N') 'Read-RtTimedYesNo returns its default'
    Assert-That ((Read-RtTimedIndex -Prompt 'Test' -Label 'Test' -ValidIndices @(1, 2) -DefaultIndex 2) -eq 2) 'Read-RtTimedIndex returns its default'

    # 3. Session log and native tool runner
    Initialize-RtSessionLog
    Assert-That ([bool]$script:SessionLog -and (Test-Path -LiteralPath $script:SessionLog)) 'session log created'
    $run = Invoke-RtNativeTool -FilePath "$env:SystemRoot\System32\cmd.exe" -Arguments '/d /c echo toolkit-test-line& exit /b 7' -Activity 'cmd test'
    Assert-That ($run.ExitCode -eq 7) "Invoke-RtNativeTool returns the exit code (got $($run.ExitCode))"
    Assert-That ((@($run.Lines) -join "`n") -match 'toolkit-test-line') 'Invoke-RtNativeTool returns the output lines'
    Assert-That ((Get-Content -LiteralPath $script:SessionLog -Raw) -match 'toolkit-test-line') 'native output is copied to the session log'

    Assert-That ((Get-ToolkitLogPath) -like (Join-Path (Join-Path $work 'logs') '*')) 'the log is written to the logs folder next to the script only'
    # Hosted mode: a stop is returned to the caller instead of ending the process
    $script:RtHosted = $true
    $hostedStopped = $false
    try { Show-RtNotice -ExitCode 2 -Lines @('hosted-mode test') } catch { $hostedStopped = ($_.Exception.Message -eq 'RtStop') }
    $script:RtHosted = $false
    Assert-That ($hostedStopped -and $script:RtStopCode -eq 2) 'Show-RtNotice throws instead of exiting when hosted (exit code kept)'
    $global:TOOLKIT_EXIT_CODE = $null

    # 4. Installed Windows and memory (read-only)
    Get-RtInstalledOsInfo
    Assert-That ($script:OsBuildInt -ge 10240) "build read from the registry ($($script:OsBuildInt))"
    Assert-That ($script:OsFamily -match '^Windows (10|11|Server)$') "OS family ($($script:OsFamily))"
    $mem = Test-ToolkitFreeMemory -MinimumMB 1024 -RecommendedMB 2048 -Purpose 'test' -Quiet
    Assert-That ($mem.TotalMB -gt 0) "free memory read ($($mem.FreeMB) MB of $($mem.TotalMB) MB)"

    # 5. Services, BitLocker, summary
    $svc = Get-Service -Name 'TrustedInstaller' -ErrorAction SilentlyContinue
    $st = Get-RtServiceStartTypeCompat -ServiceObj $svc -ServiceName 'TrustedInstaller'
    Assert-That ($st -ne 'Missing') "TrustedInstaller start type ($st)"
    $bl = Get-ToolkitBitLockerState -MountPoint $env:SystemDrive
    Assert-That ($null -ne $bl -and $null -ne $bl.PSObject.Properties['HasPreBootPin']) "BitLocker state returns a result (protection $($bl.Protection))"
    $pending = Get-ToolkitPendingReboot
    Assert-That ($null -ne $pending.PSObject.Properties['RebootPending']) "pending restart check returns a result (pending: $($pending.RebootPending))"
    $power = Get-ToolkitPowerSource
    Assert-That ($power.State -in @('OnAc', 'OnBattery', 'NoBattery', 'Unknown')) "power source ($($power.State))"
    Start-RtStage -Index 1 -Name 'Test stage'
    Complete-RtStage -Result 'Passed'
    Write-RtSummary
    Assert-That ($script:SummaryWritten -and $script:StepResults.Count -eq 1) 'run summary written'

    # 6. SFC result from CBS.log [SR] lines (language independent), on a sample file
    $cbsSample = Join-Path $work 'CBS.log'
    $since = Get-Date
    $old = $since.AddHours(-2).ToString('yyyy-MM-dd HH:mm:ss')
    $new = $since.AddSeconds(1).ToString('yyyy-MM-dd HH:mm:ss')
    Set-Content -LiteralPath $cbsSample -Encoding ASCII -Value @(
        "$old, Info                  CSI    00000005 [SR] Cannot repair member file [l:7]`"old.dll`" (earlier scan)",
        "$new, Info                  CSI    00000006 [SR] Verifying 100 (0x00000064) components",
        "$new, Info                  CSI    00000007 [SR] Beginning Verify and Repair transaction",
        "$new, Info                  CBS    Not an SR line",
        "$new, Info                  CSI    00000008 [SR] Repairing corrupted file [l:7]`"dao.dll`" from store",
        "$new, Info                  CSI    0000000a [SR] Verify complete"
    )
    $cbs = Get-RtSfcCbsSummary -Since $since -Path $cbsSample
    Assert-That ($cbs.Found -and $cbs.Verified) 'CBS.log: [SR] lines from this scan found, Verify complete seen'
    Assert-That ($cbs.Repaired -eq 1 -and $cbs.CannotRepair -eq 0) "CBS.log: lines before the scan ignored, 1 repair counted (repaired $($cbs.Repaired), cannot repair $($cbs.CannotRepair))"
    Assert-That (@($cbs.Lines).Count -eq 4) "CBS.log: only [SR] lines kept ($(@($cbs.Lines).Count))"
    Add-Content -LiteralPath $cbsSample -Encoding ASCII -Value "$new, Info                  CSI    0000000b [SR] Cannot repair member file [l:7]`"url.dll`""
    $cbs = Get-RtSfcCbsSummary -Since $since -Path $cbsSample
    Assert-That ($cbs.CannotRepair -eq 1) 'CBS.log: Cannot repair member file counted'
    Add-Content -LiteralPath $cbsSample -Encoding ASCII -Value @(
        "$new, Info                  CSI    0000000c [SR] Cannot repair member file [l:7]`"url.dll`" (repair pass)",
        "$new, Info                  CSI    0000000d [SR] Repaired file \SystemRoot\System32\[ml:7]`"dao.dll`" by copying from backup",
        "$new, Info                  CSI    0000000e [SR] Could not reproject corrupted file \??\C:\Windows\System32\[ml:7]`"ole.dll`"; source file in store is also corrupted"
    )
    $cbs = Get-RtSfcCbsSummary -Since $since -Path $cbsSample
    Assert-That ($cbs.CannotRepair -eq 2 -and $cbs.Repaired -eq 1) "CBS.log: each file counted once, reproject failure counted (repaired $($cbs.Repaired), cannot repair $($cbs.CannotRepair))"
    $cbs = Get-RtSfcCbsSummary -Since $since -Path (Join-Path $work 'missing.log')
    Assert-That (-not $cbs.Found -and $cbs.CannotRepair -eq 0) 'CBS.log missing: empty result, no error'

    # 7. Standard users able to change the script or its folder
    $aclDir = Join-Path $work 'acl'
    [void](New-Item -ItemType Directory -Path $aclDir)
    $aclFile = Join-Path $aclDir 'tool.cmd'
    Set-Content -LiteralPath $aclFile -Value 'rem test' -Encoding ASCII
    $acl = Get-Acl -LiteralPath $aclDir
    $acl.SetAccessRuleProtection($true, $false)
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $acl.SetAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($me, 'FullControl', 'ContainerInherit, ObjectInherit', 'None', 'Allow')))
    Set-Acl -LiteralPath $aclDir -AclObject $acl
    $f = Get-Acl -LiteralPath $aclFile
    $f.SetAccessRuleProtection($true, $false)
    $f.SetAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($me, 'FullControl', 'Allow')))
    Set-Acl -LiteralPath $aclFile -AclObject $f
    Assert-That ((Get-RtUserWritableReason -Path $aclFile) -eq '') 'script that only its owner can change is not flagged'
    Assert-That ((Get-RtUserWritableReason -Path $aclDir) -eq '') 'folder that only its owner can change is not flagged'
    $usersSid = New-Object Security.Principal.SecurityIdentifier('S-1-5-11')
    $f.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($usersSid, 'Modify', 'Allow')))
    Set-Acl -LiteralPath $aclFile -AclObject $f
    $why = Get-RtUserWritableReason -Path $aclFile
    Assert-That ($why -ne '') "script that Authenticated Users can modify is flagged ($why)"
    $usersRead = New-Object Security.Principal.SecurityIdentifier('S-1-5-32-545')
    $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($usersRead, 'ReadAndExecute', 'ContainerInherit, ObjectInherit', 'None', 'Allow')))
    Set-Acl -LiteralPath $aclDir -AclObject $acl
    Assert-That ((Get-RtUserWritableReason -Path $aclDir) -eq '') 'folder that Users can only read is not flagged'
    $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($usersRead, 'DeleteSubdirectoriesAndFiles', 'None', 'None', 'Allow')))
    Set-Acl -LiteralPath $aclDir -AclObject $acl
    Assert-That ((Get-RtUserWritableReason -Path $aclDir) -ne '') 'folder where Users can delete files is flagged'
    Assert-That ((Get-RtUserWritableReason -Path (Join-Path $work 'nothing-here')) -eq '') 'missing path is not flagged'

    # 8. Temporary split image clean-up
    $script:TempWim = Join-Path $work 'dism_usb_source_test.wim'
    Set-Content -LiteralPath $script:TempWim -Value 'x' -Encoding ASCII
    $tmpWimPath = $script:TempWim
    Remove-RtTempWim
    Assert-That (-not (Test-Path -LiteralPath $tmpWimPath) -and $null -eq $script:TempWim) 'temporary image removed'
    $script:TempWim = Join-Path $work 'dism_usb_source_locked.wim'
    $lockPath = $script:TempWim
    $lock = [IO.File]::Open($lockPath, [IO.FileMode]::Create, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    try { Remove-RtTempWim } finally { $lock.Dispose() }
    Assert-That ((Get-Content -LiteralPath $script:SessionLog -Raw) -match 'Could not remove the temporary image') 'a temporary image that is in use is reported, not claimed as removed'
    Remove-Item -LiteralPath $lockPath -Force -ErrorAction SilentlyContinue

    # 9. 64-bit system tools from any PowerShell
    if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
        Assert-That ($script:SysDir -like '*\Sysnative') "32-bit PowerShell reaches 64-bit tools through Sysnative ($($script:SysDir))"
    } else {
        Assert-That ($script:SysDir -like '*\System32') "native PowerShell uses System32 ($($script:SysDir))"
    }

    # 10. DISM CheckHealth (read-only), only when elevated
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        $ch = Invoke-RtDismImageOp -Operation 'CheckHealth'
        Assert-That ($ch.ExitCode -eq 0) "DISM CheckHealth exit code ($($ch.ExitCode))"
        Assert-That ($ch.ImageHealthState -in @('Healthy', 'Repairable', 'NonRepairable')) "DISM CheckHealth result parsed ($($ch.ImageHealthState))"
    } else {
        Microsoft.PowerShell.Utility\Write-Host '[SKIP] DISM CheckHealth needs an elevated session' -ForegroundColor Yellow
    }
} catch {
    Assert-That $false "unexpected error: $($_.Exception.Message) at line $($_.InvocationInfo.ScriptLineNumber)"
}

if ($script:Failures -gt 0) {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    exit 1
}
# 11. Show-RtNotice must end the whole process with its exit code (parent expects 2)
try {
    Show-RtNotice -ExitCode 2 -Lines @('[TEST] Expected stop notice.')
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
exit 1
