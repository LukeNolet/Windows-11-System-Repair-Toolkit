@echo off
setlocal EnableExtensions
echo [INFO] steps\05_discover_media.cmd - Check 6: USB/ISO/SWM Source Discovery
echo [INFO] Reusable CMD/PowerShell 5.1 subroutine module.
echo [INFO] Run windows11_repair.cmd (or dot-source this module from your own script).
echo.
pause
exit /b 1
#===PS1_START===
# ------------------------------------------------------------------------
# TIER 2: REPAIR SOURCE SELECTION (Ready-Drive USB / Mounted ISO / Split SWM)
# ------------------------------------------------------------------------
$osLabel = if ($script:OsFamily) { $script:OsFamily } else { 'Windows' }
Write-Log '[Check 6/11] Scanning ready drives D:-Z: for Windows USB or mounted ISO media...'
Update-RepairProgress -Stage 'Tier 2: Repair Source' -Operation "Scanning drives for $osLabel USB/ISO/SWM media" -Percent 15
$useLocalMedia = $false
$dismSourceArg = $null
$foundMedia    = $null
$foundType     = $null
$foundSwm      = $null
$swmPattern    = $null

foreach ($drv in ([IO.DriveInfo]::GetDrives() | Where-Object { $_.Name -match '^[D-Z]:\\$' })) {
    $ltr = $drv.Name.Substring(0,2)
    if (-not $drv.IsReady) {
        Write-Log "  [Drive] $ltr (Type: $($drv.DriveType), Format: NOT_READY)"
        continue
    }
    Write-Log "  [Drive] $ltr (Type: $($drv.DriveType), Format: $($drv.DriveFormat))"
    $archSub = if ([Environment]::Is64BitOperatingSystem) { 'x64' } else { 'x86' }
    if (-not $foundMedia) {
        foreach ($cand in @(
            @{ Path = "$ltr\sources\install.wim";          Type = 'WIM' },
            @{ Path = "$ltr\sources\install.esd";          Type = 'ESD' },
            @{ Path = "$ltr\$archSub\sources\install.wim"; Type = 'WIM' },
            @{ Path = "$ltr\$archSub\sources\install.esd"; Type = 'ESD' }
        )) {
            if (Test-Path -LiteralPath $cand.Path) {
                $foundMedia = $cand.Path
                $foundType  = $cand.Type
                Write-Log "    [MATCH] Found $($cand.Path)"
                break
            }
        }
        if (-not $foundMedia -and -not $foundSwm) {
            foreach ($swm in @("$ltr\sources\install.swm", "$ltr\$archSub\sources\install.swm")) {
                if (Test-Path -LiteralPath $swm) {
                    $foundSwm   = $swm
                    $swmPattern = Join-Path ([IO.Path]::GetDirectoryName($swm)) 'install*.swm'
                    Write-Log "    [MATCH] Found split FAT32 WIM $swm"
                    break
                }
            }
        }
    }
}

$selectedFile = $null
$isSplitSwm   = $false
if ($foundMedia) {
    $ans = Read-TimedYesNo -Prompt "Use detected media ($foundMedia) as local DISM /RestoreHealth source?" -Label 'Local USB/ISO Media' -TimeoutSeconds 90 -Default 'N'
    if ($ans -eq 'Y') { $selectedFile = $foundMedia }
    elseif ($ans -eq 'CANCEL') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @('[STOPPED] Cancelled during media source selection.')
    }
} elseif ($foundSwm) {
    $ans = Read-TimedYesNo -Prompt "Export an edition from split FAT32 USB ($foundSwm) to temp WIM on $env:SystemDrive?" -Label 'Split SWM Export' -TimeoutSeconds 90 -Default 'N'
    if ($ans -eq 'Y') { $selectedFile = $foundSwm; $isSplitSwm = $true }
    elseif ($ans -eq 'CANCEL') {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @('[STOPPED] Cancelled during split USB media selection.')
    }
} else {
    Write-Log '  [PASS] No USB/ISO installation media detected on D:-Z:; using online Windows Update.'
}

if ($selectedFile) {
    Write-Log "  [Running] Get-WindowsImageCompat -ImagePath `"$selectedFile`""
    $images = @(Get-WindowsImageCompat -ImagePath $selectedFile)
    foreach ($img in $images) {
        Write-Host ("    Index {0}: {1}" -f $img.ImageIndex, $img.ImageName)
        Write-LogOnly ("    [Image] Index=$($img.ImageIndex) Name=$($img.ImageName)")
    }

    $matchPattern = switch ($script:OsEdition) {
        'CoreSingleLanguage'       { 'Home Single Language' }
        'CoreCountrySpecific'      { 'Home China' }
        'CoreN'                    { 'Home N' }
        'Core'                     { 'Home' }
        'ProfessionalWorkstation'  { 'Pro for Workstations' }
        'ProfessionalWorkstationN' { 'Pro N for Workstations' }
        'ProfessionalEducation'    { 'Pro Education' }
        'ProfessionalEducationN'   { 'Pro Education N' }
        'ProfessionalN'            { 'Pro N' }
        'Professional'             { 'Pro' }
        'EnterpriseSN'             { 'Enterprise N LTSC|Enterprise N LTSB' }
        'EnterpriseS'              { 'Enterprise LTSC|Enterprise LTSB' }
        'IoTEnterpriseS'           { 'IoT Enterprise LTSC' }
        'EnterpriseN'              { 'Enterprise N' }
        'EducationN'               { 'Education N' }
        default                    { [regex]::Escape($script:OsEdition) }
    }
    $defaultIdx = 1
    $exactMatch = $false
    foreach ($img in $images) {
        if ($img.ImageName -match "(^|\s)($matchPattern)$") {
            $defaultIdx = $img.ImageIndex
            $exactMatch = $true
            break
        }
    }
    if (-not $exactMatch) {
        foreach ($img in $images) {
            if ($img.ImageName -match "($matchPattern)") {
                $defaultIdx = $img.ImageIndex
                break
            }
        }
    }
    Write-Log "  [Auto-Match] Suggested index for $($script:OsEdition): $defaultIdx"

    $validIndices = @($images | ForEach-Object { [int]$_.ImageIndex })
    $chosenIdx = Read-TimedIndex -Prompt 'Enter the Index number matching your Windows edition' -Label 'Media Image Index' -ValidIndices $validIndices -DefaultIndex $defaultIdx -TimeoutSeconds 90
    if ($chosenIdx -lt 0) {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @('[STOPPED] Cancelled during Windows media image index selection.')
    }
    if ($validIndices -notcontains $chosenIdx) {
        Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
            "[ERROR] Invalid image index entered ($chosenIdx).",
            "Valid indices for this media: $($validIndices -join ', ').",
            'Re-run and select a valid image index.'
        )
    }
    $detail = Get-WindowsImageCompat -ImagePath $selectedFile -Index $chosenIdx
    $spBuild = Get-Prop $detail 'SPBuild' 'N/A'
    Write-Log "  [Selected Media] Index=$($detail.ImageIndex) | Name=$($detail.ImageName) | Version=$($detail.Version) | SPBuild=$spBuild"

    $mismatch   = $false
    $osBuildInt = 0
    [void][int]::TryParse(($script:OsBuild -replace '[^0-9]',''), [ref]$osBuildInt)
    $mediaBuildInt = 0
    [version]$mediaVer = $null
    if ([version]::TryParse("$($detail.Version)", [ref]$mediaVer)) {
        $mediaBuildInt = $mediaVer.Build
    }
    $buildDiffers = $false
    $sharedEnablement = $false
    if ($osBuildInt -gt 0) {
        if ($mediaBuildInt -gt 0) {
            if ($mediaBuildInt -ne $osBuildInt) {
                $win10v19Shared = ($osBuildInt -ge 18362 -and $osBuildInt -le 18363 -and $mediaBuildInt -ge 18362 -and $mediaBuildInt -le 18363)
                $win10Shared    = ($osBuildInt -ge 19041 -and $osBuildInt -le 19045 -and $mediaBuildInt -ge 19041 -and $mediaBuildInt -le 19045)
                $win11Shared    = ($osBuildInt -ge 22621 -and $osBuildInt -le 22631 -and $mediaBuildInt -ge 22621 -and $mediaBuildInt -le 22631)
                if ($win10v19Shared -or $win10Shared -or $win11Shared) {
                    $sharedEnablement = $true
                } else {
                    $buildDiffers = $true
                }
            }
        } else {
            $buildDiffers = ("$($detail.Version)" -notlike "*$osBuildInt*")
        }
    }
    if ($sharedEnablement) {
        Write-Log "  [INFO] Shared enablement-package servicing branch matched (Media build $mediaBuildInt vs OS build $osBuildInt)."
        Write-Log '         Base WIM is branch-compatible; if DISM reports 0x800f081f due to newer cumulative updates, use refreshed media or Windows Update.'
    }
    if ($buildDiffers) {
        $mismatch = $true
        Write-Log "  [SANITY WARN] Media version ($($detail.Version)) differs from installed build ($($script:OsBuild))!"
        if (($osBuildInt -ge 22000 -and $mediaBuildInt -gt 0 -and $mediaBuildInt -lt 22000) -or ($osBuildInt -lt 22000 -and $mediaBuildInt -ge 22000)) {
            Write-Log '  [OS FAMILY MISMATCH] Selected media and installed OS are different Windows generations (Windows 10 vs Windows 11)!'
        }
        if ($osBuildInt -ge 26100) {
            Write-Log '  [24H2/25H2/26H2 NOTE] Windows 11 24H2/25H2/26H2 use checkpoint cumulative updates; an older base ISO may trigger 0x800f081f/0x800f0915.'
        }
    }
    if ($script:OsEdition -match 'Enterprise|Education|IoT' -and $detail.ImageName -notmatch 'Enterprise|Education|Business|IoT') {
        $mismatch = $true
        Write-Log "  [SANITY WARN] Installed edition ($($script:OsEdition)) differs from selected media ($($detail.ImageName))!"
    }
    if ($mismatch) {
        $ans = Read-TimedYesNo -Prompt "Media differs from installed Windows ($($script:OsEdition) / $($script:OsBuild)). Use anyway?" -Label 'Media Mismatch' -TimeoutSeconds 90 -Default 'N'
        if ($ans -ne 'Y') {
            Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                '[STOPPED] Aborted due to Windows media edition/build mismatch.',
                "Installed: $($script:OsName) ($($script:OsEdition), Build $($script:OsBuild))",
                "Selected : $($detail.ImageName) (Version $($detail.Version))",
                "Use matching $osLabel media or run online Windows Update mode."
            )
        }
    }

    if ($isSplitSwm) {
        $sysDriveLtr = $env:SystemDrive.Substring(0,1)
        $freeGb = [int][Math]::Floor((Get-PSDrive -Name $sysDriveLtr -PSProvider FileSystem).Free / 1GB)
        Write-Log "  [Disk Check] Free space on $env:SystemDrive before .swm export: $freeGb GB (8 GB recommended)."
        if ($freeGb -lt 8) {
            $ans = Read-TimedYesNo -Prompt "Low disk space ($freeGb GB free) for temp WIM export. Continue anyway?" -Label 'Low-Space SWM Export' -TimeoutSeconds 90 -Default 'N'
            if ($ans -ne 'Y') {
                Show-RepairNotice -IsElevated -ExitCode 1 -Lines @(
                    "[STOPPED] Insufficient disk space ($freeGb GB free) for split USB export.",
                    "Free at least 8 GB on $env:SystemDrive or run online Windows Update mode."
                )
            }
        }
        $script:TempWim = "$env:SystemRoot\Temp\dism_usb_source.wim"
        Remove-TempWim
        $script:TempWim = "$env:SystemRoot\Temp\dism_usb_source.wim"
        Update-RepairProgress -Stage 'Tier 2: Exporting Split WIM' -Operation 'Exporting FAT32 install.swm to temporary WIM' -Percent 20
        Write-Log "  [Running] dism.exe /Export-Image /SourceImageFile:`"$selectedFile`" /SWMFile:`"$swmPattern`" /SourceIndex:$chosenIdx /DestinationImageFile:`"$($script:TempWim)`" /CheckIntegrity"
        & "$env:SystemRoot\System32\dism.exe" /Export-Image "/SourceImageFile:$selectedFile" "/SWMFile:$swmPattern" "/SourceIndex:$chosenIdx" "/DestinationImageFile:$($script:TempWim)" /CheckIntegrity
        if ($LASTEXITCODE -ne 0) { Invoke-DismFailure -Code $LASTEXITCODE }
        $dismSourceArg = "/Source:WIM:$($script:TempWim):1"
    } else {
        $dismSourceArg = "/Source:${foundType}:${selectedFile}:${chosenIdx}"
    }
    $useLocalMedia = $true
    Write-Log "  [PASS] Configured offline DISM source: $dismSourceArg /LimitAccess"
}
