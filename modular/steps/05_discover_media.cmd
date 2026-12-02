@echo off
setlocal EnableExtensions
echo [INFO] steps\05_discover_media.cmd - Check 6: USB or ISO repair source and image index
echo [INFO] This is a module of modular\windows11_repair.cmd and does nothing on its own.
echo [INFO] Run modular\windows11_repair.cmd instead.
echo.
pause
exit /b 1
#===PS1_START===
# Module steps\05_discover_media.cmd of the modular System Repair Toolkit.
# Source of truth: node scripts/sync-modules.mjs copies the code below into
# windows11_repair.cmd and windows_repair_compat.cmd between "# >>> MODULE" markers.

function Find-RtLocalMediaCandidate {
    $foundMedia = $null; $foundType = $null; $foundSwm = $null; $swmPattern = $null
    $archSub = if ([Environment]::Is64BitOperatingSystem) { 'x64' } else { 'x86' }
    foreach ($drv in ([IO.DriveInfo]::GetDrives() | Where-Object { $_.Name -match '^[D-Z]:\\$' })) {
        $ltr = $drv.Name.Substring(0,2)
        if (-not $drv.IsReady) {
            Write-RtLogOnly "  [Drive] $ltr ($($drv.DriveType), not ready)"
            continue
        }
        Write-RtLogOnly "  [Drive] $ltr ($($drv.DriveType), $($drv.DriveFormat))"
        if ($foundMedia) { continue }

        foreach ($cand in @(
            @{ Path = "$ltr\sources\install.wim";          Type = 'WIM' },
            @{ Path = "$ltr\sources\install.esd";          Type = 'ESD' },
            @{ Path = "$ltr\$archSub\sources\install.wim"; Type = 'WIM' },
            @{ Path = "$ltr\$archSub\sources\install.esd"; Type = 'ESD' }
        )) {
            if (Test-Path -LiteralPath $cand.Path) {
                $foundMedia = $cand.Path
                $foundType  = $cand.Type
                Write-RtLog "    [FOUND] $($cand.Path)"
                break
            }
        }
        if ($foundMedia -or $foundSwm) { continue }

        foreach ($swm in @("$ltr\sources\install.swm", "$ltr\$archSub\sources\install.swm")) {
            if (Test-Path -LiteralPath $swm) {
                $foundSwm   = $swm
                $swmPattern = Join-Path ([IO.Path]::GetDirectoryName($swm)) 'install*.swm'
                Write-RtLog "    [FOUND] Split image $swm"
                break
            }
        }
    }
    return [PSCustomObject]@{
        MediaPath  = $foundMedia
        MediaType  = $foundType
        SwmPath    = $foundSwm
        SwmPattern = $swmPattern
    }
}

function Resolve-RtSource {
    $osLabel = $script:OsFamily
    Write-RtLog "[Check 6/11] Looking for $osLabel USB or mounted ISO media on drives D: to Z:..."
    $scan         = Find-RtLocalMediaCandidate
    $selectedFile = $null
    $isSplitSwm   = $false

    if ($scan.MediaPath) {
        $ans = Read-RtTimedYesNo -Prompt "Use $($scan.MediaPath) as the repair source instead of Windows Update?" -Label 'Local media' -TimeoutSeconds 90 -Default 'N'
        if ($ans -eq 'Y') { $selectedFile = $scan.MediaPath }
        elseif ($ans -eq 'CANCEL') { Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Cancelled while choosing the repair source.') }
    } elseif ($scan.SwmPath) {
        $ans = Read-RtTimedYesNo -Prompt "Export one edition from the split image $($scan.SwmPath) to a temporary file on $env:SystemDrive and use it?" -Label 'Split image' -TimeoutSeconds 90 -Default 'N'
        if ($ans -eq 'Y') { $selectedFile = $scan.SwmPath; $isSplitSwm = $true }
        elseif ($ans -eq 'CANCEL') { Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Cancelled while choosing the repair source.') }
    } else {
        Write-RtLog '  [PASS] No install media found; Windows Update will be the repair source.'
    }

    if (-not $selectedFile) {
        return [PSCustomObject]@{ UseLocalMedia = $false; DismSourceArg = $null }
    }

    $images = @(Get-RtWindowsImageCompat -ImagePath $selectedFile)
    if ($images.Count -eq 0) {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] DISM listed no editions in $selectedFile.",
            "Check the media with: dism /Get-WimInfo /WimFile:`"$selectedFile`"",
            'Use other media, or run again without media to use Windows Update.'
        )
    }
    foreach ($img in $images) {
        Write-RtLog ('    Index {0}: {1}' -f $img.ImageIndex, $img.ImageName)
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
    $matchedImg = $images | Where-Object { $_.ImageName -match "(^|\s)($matchPattern)$" } | Select-Object -First 1
    if (-not $matchedImg) {
        $matchedImg = $images | Where-Object { $_.ImageName -match "($matchPattern)" } | Select-Object -First 1
    }
    if ($matchedImg) { $defaultIdx = [int]$matchedImg.ImageIndex }
    Write-RtLog "  [Match] Suggested index for $($script:OsEdition): $defaultIdx"

    $validIndices = @($images | ForEach-Object { [int]$_.ImageIndex })
    $chosenIdx    = Read-RtTimedIndex -Prompt 'Index of the edition that matches this PC' -Label 'Image index' -ValidIndices $validIndices -DefaultIndex $defaultIdx -TimeoutSeconds 90
    if ($chosenIdx -lt 0) {
        Show-RtNotice -ExitCode 2 -Lines @('[STOPPED] Cancelled while choosing the image index.')
    }
    if ($validIndices -notcontains $chosenIdx) {
        Show-RtNotice -ExitCode 2 -Lines @(
            "[STOPPED] Index $chosenIdx is not in this image.",
            "Valid indexes: $($validIndices -join ', '). Run the script again and pick one of them."
        )
    }

    $detail  = Get-RtWindowsImageCompat -ImagePath $selectedFile -Index $chosenIdx
    $spBuild = Get-ToolkitSafeProperty $detail 'SPBuild' 'N/A'
    Write-RtLog "  [Selected] Index $($detail.ImageIndex): $($detail.ImageName), version $($detail.Version), service pack build $spBuild"

    $osBuildInt    = $script:OsBuildInt
    $mediaBuildInt = 0
    [version]$mediaVer = $null
    if ([version]::TryParse("$($detail.Version)", [ref]$mediaVer)) { $mediaBuildInt = $mediaVer.Build }

    # Builds that share one servicing branch through an enablement package
    $branches = @(@(18362, 18363), @(19041, 19045), @(22621, 22631), @(26100, 26200))
    $buildDiffers     = $false
    $sharedEnablement = $false
    if ($osBuildInt -gt 0 -and $mediaBuildInt -gt 0 -and $mediaBuildInt -ne $osBuildInt) {
        foreach ($b in $branches) {
            if ($osBuildInt -ge $b[0] -and $osBuildInt -le $b[1] -and $mediaBuildInt -ge $b[0] -and $mediaBuildInt -le $b[1]) { $sharedEnablement = $true }
        }
        if (-not $sharedEnablement) { $buildDiffers = $true }
    } elseif ($osBuildInt -gt 0 -and $mediaBuildInt -eq 0) {
        $buildDiffers = ("$($detail.Version)" -notlike "*$osBuildInt*")
    }

    if ($sharedEnablement) {
        Write-RtLog "  [INFO] Media build $mediaBuildInt and installed build $osBuildInt share one servicing branch (enablement package)."
        Write-RtLog '         If DISM still reports 0x800F081F, the media is older than the installed updates: use newer media or Windows Update.'
    }

    $mismatch = $false
    if ($buildDiffers) {
        $mismatch = $true
        Write-RtLog "  [WARN] Media version $($detail.Version) does not match installed build $($script:OsBuild)."
        if (($osBuildInt -ge 22000 -and $mediaBuildInt -gt 0 -and $mediaBuildInt -lt 22000) -or ($osBuildInt -gt 0 -and $osBuildInt -lt 22000 -and $mediaBuildInt -ge 22000)) {
            Write-RtLog '  [WARN] The media and the installed system are different Windows generations (Windows 10 and Windows 11).'
        }
    }
    if ($osBuildInt -ge 26100) {
        Write-RtLog '  [NOTE] Windows 11 24H2 and later use checkpoint cumulative updates; media older than the installed update level can fail with 0x800F081F or 0x800F0915.'
    }
    if ($script:OsEdition -match 'Enterprise|Education|IoT' -and $detail.ImageName -notmatch 'Enterprise|Education|Business|IoT') {
        $mismatch = $true
        Write-RtLog "  [WARN] Installed edition $($script:OsEdition) is not in the selected image ($($detail.ImageName))."
    }
    if ($mismatch) {
        $ok = Confirm-RtRiskyStep -Word 'CONTINUE' -Prompt 'Repair from media that does not match this PC?' -Details @(
            "Installed: $($script:OsName) ($($script:OsEdition), build $($script:OsBuild))",
            "Selected : $($detail.ImageName) (version $($detail.Version))",
            'Mismatched media usually fails with 0x800F081F and can install wrong file versions.'
        )
        if (-not $ok) {
            Show-RtNotice -ExitCode 2 -Lines @(
                '[STOPPED] The selected media does not match the installed Windows.',
                "Use matching $osLabel media, or run again without media to use Windows Update."
            )
        }
    }

    if ($isSplitSwm) {
        # Leftovers from an interrupted earlier run (plain files only, never links) are removed first.
        Get-ChildItem -LiteralPath "$env:SystemRoot\Temp" -Filter 'dism_usb_source*.wim' -Force -ErrorAction SilentlyContinue |
            Where-Object { -not $_.PSIsContainer -and -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } |
            ForEach-Object {
                Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
                if (-not (Test-Path -LiteralPath $_.FullName)) { Write-RtLog "  [Cleanup] Removed a temporary image left by an earlier run: $($_.FullName)" }
            }
        $sysDriveLtr = $env:SystemDrive.Substring(0,1)
        $freeGb      = [int][Math]::Floor((Get-PSDrive -Name $sysDriveLtr -PSProvider FileSystem).Free / 1GB)
        Write-RtLog "  [Disk] $freeGb GB free on $env:SystemDrive (8 GB recommended for the export)."
        if ($freeGb -lt 8) {
            $ans = Read-RtTimedYesNo -Prompt "Only $freeGb GB free for the temporary image. Continue anyway?" -Label 'Low space for export' -TimeoutSeconds 90 -Default 'N'
            if ($ans -ne 'Y') {
                Show-RtNotice -ExitCode 2 -Lines @(
                    "[STOPPED] Not enough free space ($freeGb GB) to export the split image.",
                    "Free at least 8 GB on $env:SystemDrive, or run again without media to use Windows Update."
                )
            }
        }
        # A new name every run: /Export-Image appends to an existing .wim, so a stale
        # file left by an earlier run would shift the exported edition off index 1.
        $script:TempWim = Join-Path "$env:SystemRoot\Temp" ('dism_usb_source_{0}.wim' -f [Guid]::NewGuid().ToString('N'))
        $exportArgs = '/English /Export-Image /SourceImageFile:"{0}" /SWMFile:"{1}" /SourceIndex:{2} /DestinationImageFile:"{3}" /CheckIntegrity' -f $selectedFile, $scan.SwmPattern, $chosenIdx, $script:TempWim
        $exp = Invoke-RtNativeTool -FilePath "$script:SysDir\dism.exe" -Arguments $exportArgs -Activity 'Exporting the split image'
        if ($exp.ExitCode -ne 0) { Invoke-RtDismFailure -Code $exp.ExitCode }
        $dismSourceArg = "/Source:WIM:$($script:TempWim):1"
    } else {
        $dismSourceArg = "/Source:$($scan.MediaType):${selectedFile}:${chosenIdx}"
    }

    Write-RtLog "  [PASS] Repair source: $dismSourceArg /LimitAccess"
    return [PSCustomObject]@{ UseLocalMedia = $true; DismSourceArg = $dismSourceArg }
}
