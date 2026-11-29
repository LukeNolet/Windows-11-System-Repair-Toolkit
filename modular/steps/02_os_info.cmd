@echo off
setlocal EnableExtensions
echo [INFO] steps\02_os_info.cmd - Installed OS Edition/Build Detection
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
$script:OsName    = ''
$script:OsEdition = ''
$script:OsVersion = ''
$script:OsBuild   = ''
$script:OsUbr     = ''
$script:OsType    = ''

# System Info: Current installed Windows edition, version, build, UBR
Write-Log '[System Info] Detecting installed Windows edition and build...'
$cv        = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
$osCim     = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction SilentlyContinue
$osCaption = "$(Get-Prop $osCim 'Caption')".Trim()
$script:OsName    = if ($osCaption) { $osCaption } else { "$(Get-Prop $cv 'ProductName')" }
$script:OsEdition = "$(Get-Prop $cv 'EditionID')"
$script:OsVersion = "$(Get-Prop $cv 'DisplayVersion')"
$script:OsBuild   = "$(Get-Prop $cv 'CurrentBuild')"
$script:OsUbr     = "$(Get-Prop $cv 'UBR')"
$script:OsType    = "$(Get-Prop $cv 'InstallationType')"
Write-Log "  OS Name          : $($script:OsName)"
Write-Log "  EditionID        : $($script:OsEdition)"
Write-Log "  DisplayVersion   : $($script:OsVersion)"
Write-Log "  CurrentBuild     : $($script:OsBuild) (UBR: $($script:OsUbr))"
Write-Log "  InstallationType : $($script:OsType)"
if ($script:OsEdition -match 'Enterprise|Education|IoT') {
    Write-Log "  [SANITY NOTE] Business/Enterprise/Education edition detected ($($script:OsEdition))."
    Write-Log "                Standard Home/Pro consumer USBs do NOT contain $($script:OsEdition) source files."
}
