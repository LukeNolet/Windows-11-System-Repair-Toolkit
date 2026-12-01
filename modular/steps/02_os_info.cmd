@echo off
setlocal EnableExtensions
echo [INFO] steps\02_os_info.cmd - Installed OS Edition/Build Detection
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
$script:OsName     = ''
$script:OsEdition  = ''
$script:OsVersion  = ''
$script:OsBuild    = ''
$script:OsBuildInt = 0
$script:OsUbr      = ''
$script:OsType     = ''
$script:OsFamily   = 'Windows 10/11'

# System Info: Current installed Windows edition, version, build, UBR (Win 10 1507+ & Win 11 21H2-26H2)
Write-Log '[System Info] Detecting installed Windows edition and build...'
$cv        = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
$osCim     = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction SilentlyContinue
$osCaption = "$(Get-Prop $osCim 'Caption')".Trim()
$script:OsName    = if ($osCaption) { $osCaption } else { "$(Get-Prop $cv 'ProductName' 'Windows')" }
$script:OsEdition = "$(Get-Prop $cv 'EditionID')"
$dispVer          = "$(Get-Prop $cv 'DisplayVersion')".Trim()
$relId            = "$(Get-Prop $cv 'ReleaseId')".Trim()
$verSource        = 'DisplayVersion'
if ($dispVer) {
    $script:OsVersion = $dispVer
} elseif ($relId) {
    $script:OsVersion = $relId
    $verSource        = 'ReleaseId (Win 10 1507-2004 / LTSC)'
} else {
    $script:OsVersion = 'N/A'
    $verSource        = 'Unavailable'
}
$curBuild = "$(Get-Prop $cv 'CurrentBuild')".Trim()
if (-not $curBuild) { $curBuild = "$(Get-Prop $cv 'CurrentBuildNumber')".Trim() }
$script:OsBuild   = $curBuild
$bParsed          = 0
if ([int]::TryParse(($script:OsBuild -replace '[^0-9]',''), [ref]$bParsed)) {
    $script:OsBuildInt = $bParsed
}
$ubrVal           = Get-Prop $cv 'UBR' $null
$script:OsUbr     = if ($null -ne $ubrVal -and "$ubrVal" -ne '') { "$ubrVal" } else { 'N/A' }
$script:OsType    = "$(Get-Prop $cv 'InstallationType')"
if ($script:OsBuildInt -ge 22000) {
    $script:OsFamily = 'Windows 11'
} elseif ($script:OsBuildInt -ge 10240) {
    $script:OsFamily = 'Windows 10'
} else {
    $script:OsFamily = 'Windows'
}

Write-Log "  OS Family        : $($script:OsFamily)"
Write-Log "  OS Name          : $($script:OsName)"
Write-Log "  EditionID        : $($script:OsEdition)"
Write-Log "  Version          : $($script:OsVersion) [$verSource]"
Write-Log "  CurrentBuild     : $($script:OsBuild) (UBR: $($script:OsUbr))"
Write-Log "  InstallationType : $($script:OsType)"
if ($script:OsEdition -match 'Enterprise|Education|IoT') {
    Write-Log "  [SANITY NOTE] Business/Enterprise/LTSC/Education edition detected ($($script:OsEdition))."
    Write-Log "                Standard Home/Pro consumer USBs do NOT contain $($script:OsEdition) source files."
}
