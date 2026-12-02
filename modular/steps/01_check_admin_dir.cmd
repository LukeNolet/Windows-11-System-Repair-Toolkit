@echo off
setlocal EnableExtensions
echo [INFO] steps\01_check_admin_dir.cmd - Check 1: Administrator rights and launch folder
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\01_check_admin_dir.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Get-RtUserWritableReason {
    # Returns why standard users can change -Path, or '' when they cannot (or when it
    # cannot be told). Checks allow entries for Everyone, Authenticated Users, Users
    # and INTERACTIVE (by SID, so it works in every display language). A file counts
    # when they can write, delete or re-permission it; a folder when they can delete
    # its files or re-permission it. Fixed drives without NTFS or ReFS permissions
    # (FAT32, exFAT) count as writable; a removable USB stick does not, because the
    # README suggests running from one the technician keeps.
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return '' }
    $userSids = @('S-1-1-0', 'S-1-5-11', 'S-1-5-32-545', 'S-1-5-4')
    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        $root = [IO.Path]::GetPathRoot($item.FullName)
        if ($root -match '^[A-Za-z]:\\$') {
            $drv = New-Object IO.DriveInfo($root)
            if ($drv.IsReady -and $drv.DriveType -eq [IO.DriveType]::Fixed -and $drv.DriveFormat -notmatch '^(NTFS|ReFS)$') {
                return "the $($drv.DriveFormat) drive $($root.TrimEnd('\')) has no file permissions"
            }
        }
        $isDir = [bool]$item.PSIsContainer
        $fsr   = [Security.AccessControl.FileSystemRights]
        $mask  = if ($isDir) {
            [int]($fsr::DeleteSubdirectoriesAndFiles -bor $fsr::ChangePermissions -bor $fsr::TakeOwnership)
        } else {
            [int]($fsr::WriteData -bor $fsr::AppendData -bor $fsr::Delete -bor $fsr::ChangePermissions -bor $fsr::TakeOwnership)
        }
        $acl = Get-Acl -LiteralPath $item.FullName -ErrorAction Stop
        foreach ($ace in $acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
            if ($ace.AccessControlType -ne [Security.AccessControl.AccessControlType]::Allow) { continue }
            if (($ace.PropagationFlags -band [Security.AccessControl.PropagationFlags]::InheritOnly) -ne 0) { continue }
            $sid = $ace.IdentityReference.Value
            if ($userSids -notcontains $sid) { continue }
            if (([int]$ace.FileSystemRights -band $mask) -ne 0) {
                $who = try { $ace.IdentityReference.Translate([Security.Principal.NTAccount]).Value } catch { $sid }
                return "$who has $($ace.FileSystemRights) on $($item.FullName)"
            }
        }
    } catch {
        return ''
    }
    return ''
}

function Test-RtAdminAndLaunchDir {
    Write-RtLog '[Check 1/11] Checking Administrator rights...'
    if (-not (Test-ToolkitAdministrator)) {
        Show-RtNotice -ExitCode 1 -Lines @(
            '[ERROR] This script must run as Administrator.',
            'Right-click the script and choose "Run as administrator", or accept the UAC prompt the launcher shows.'
        )
    }
    Write-RtLog '  [PASS] Running as Administrator.'

    Write-RtLog '[Check 1b/11] Checking the launch folder...'
    $unsafePrefixes = @($env:USERPROFILE, $env:PUBLIC, $env:TEMP, "$env:SystemRoot\Temp") | Where-Object { $_ }
    $normDir = $ScriptDir.TrimEnd('\') + '\'
    foreach ($pfx in $unsafePrefixes) {
        if ($normDir.StartsWith(($pfx.TrimEnd('\') + '\'), [StringComparison]::OrdinalIgnoreCase)) {
            $script:UnsafeDir = $true
            break
        }
    }
    if (-not $script:UnsafeDir) {
        # Folders made at the root of C: (for example C:\Scripts) inherit write access
        # for Authenticated Users, so the folder and script permissions are read too.
        foreach ($p in @($ScriptPath, $ScriptDir)) {
            if ([string]::IsNullOrWhiteSpace($p)) { continue }
            $why = Get-RtUserWritableReason -Path $p
            if ($why) {
                $script:UnsafeDir = $true
                Write-RtLog "  [INFO] $why"
                break
            }
        }
    }
    if ($script:UnsafeDir) {
        Write-RtLog "  [WARN] Standard users can write to `"$ScriptDir`"."
        Write-RtLog '         An admin-only folder (for example C:\ProgramData\Scripts) is safer.'
        $ans = Read-RtTimedYesNo -Prompt 'Run from this folder anyway?' -Label 'Launch folder' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RtNotice -ExitCode 2 -Lines @(
                '[STOPPED] The script was started from a folder that standard users can write to.',
                "Location: $ScriptDir",
                'Move it to an administrator-only folder and run it again.'
            )
        }
        Write-RtLog '  [INFO] Continuing without a log file (logs are written only next to the script).'
    } else {
        Write-RtLog "  [PASS] Standard users cannot change `"$ScriptDir`" or the script."
    }

    Initialize-RtSessionLog
    $g = $script:Guards
    if ($g) {
        $qe = if ($g.QuickEditOff) { 'QuickEdit off (a stray click cannot pause the run)' } else { 'QuickEdit unchanged' }
        $sl = if ($g.SleepGuard) { 'sleep blocked while running' } else { 'sleep not blocked' }
        $ns = if ($g.NoScroll) { 'no-scroll screen on (full output is replayed at the end)' } else { 'normal scrolling' }
        Write-RtLog "[Console] $($g.Host): $qe, $sl, $ns."
    }
}
