@echo off
setlocal EnableExtensions
echo [INFO] steps\02_os_info.cmd - Installed Windows edition, build and free memory
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\02_os_info.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Get-RtInstalledOsInfo {
    Write-RtLog '[System Info] Reading the installed Windows edition, build and memory...'
    $os = Get-ToolkitOsInfo
    $osCim = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction SilentlyContinue
    $caption = "$(Get-ToolkitSafeProperty $osCim 'Caption')".Trim()

    $script:OsName     = if ($caption) { $caption } else { $os.ProductName }
    $script:OsEdition  = "$($os.EditionId)"
    $script:OsVersion  = if ($os.DisplayVersion) { "$($os.DisplayVersion)" } else { 'N/A' }
    $script:OsBuildInt = [int]$os.Build
    $script:OsBuild    = "$($os.Build)"
    $script:OsUbr      = if ($os.Ubr -ge 0) { "$($os.Ubr)" } else { 'N/A' }
    $script:OsType     = "$($os.InstallationType)"
    $script:OsFamily   = if ($os.Family -eq 'Windows Server') { 'Windows Server' } elseif ($script:OsBuildInt -ge 22000) { 'Windows 11' } else { 'Windows 10' }

    Write-RtLog "  OS family        : $($script:OsFamily)"
    Write-RtLog "  OS name          : $($script:OsName)"
    Write-RtLog "  EditionID        : $($script:OsEdition)"
    Write-RtLog "  Version          : $($script:OsVersion)"
    Write-RtLog "  Build            : $($os.FullBuild) ($($os.Architecture))"
    Write-RtLog "  InstallationType : $($script:OsType)"
    if ($script:OsFamily -eq 'Windows Server') {
        Write-RtLog '  [NOTE] Windows Server detected. The toolkit is written for Windows 10 and 11 clients; the DISM and SFC steps are the same.'
    }
    if ($script:OsEdition -match 'Enterprise|Education|IoT') {
        Write-RtLog "  [NOTE] $($script:OsEdition): consumer Home/Pro USB media does not contain this edition."
    }
    $mem = Test-ToolkitFreeMemory -MinimumMB 1024 -RecommendedMB 2048 -Purpose 'DISM and SFC'
    Write-RtLogOnly "  Memory           : $($mem.Level) - $($mem.Message)"
}
