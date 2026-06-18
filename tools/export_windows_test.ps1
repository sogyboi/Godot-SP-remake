param(
    [switch]$SkipTemplateDownload,
    [switch]$SkipInstaller
)

$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BuildRoot = Join-Path $ProjectRoot "build\\windows"
$PortableDir = Join-Path $BuildRoot "portable"
$InstallerDir = Join-Path $BuildRoot "installer"
$ZipPath = Join-Path $BuildRoot "SpiritStoneRemake-portable.zip"
$ExePath = Join-Path $PortableDir "SpiritStoneRemake.exe"
$InstallerScript = Join-Path $PSScriptRoot "windows_installer_test.iss"
$TemplateVersion = "4.6.2.stable"
$TemplateDir = Join-Path $env:APPDATA "Godot\\export_templates\\$TemplateVersion"
$TemplateZip = Join-Path $env:TEMP "Godot_v4.6.2-stable_export_templates.tpz"
$TemplateZipForExtract = Join-Path $env:TEMP "Godot_v4.6.2-stable_export_templates.zip"
$TemplateUrl = "https://github.com/godotengine/godot/releases/download/4.6.2-stable/Godot_v4.6.2-stable_export_templates.tpz"

function Find-GodotConsole {
    $candidates = @(
        "C:\\Users\\kylep\\Desktop\\Godot_v4.6.2-stable_win64.exe\\Godot_v4.6.2-stable_win64_console.exe"
    )
    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) {
            return $candidate
        }
    }
    $command = Get-Command godot*,*Godot* -ErrorAction SilentlyContinue |
        Where-Object { $_.Source -like "*console*.exe" -or $_.Source -like "*Godot*.exe" } |
        Select-Object -First 1 -ExpandProperty Source
    if ($command) {
        return $command
    }
    throw "Could not find a Godot Windows console executable."
}

function Ensure-WindowsExportTemplates {
    $releaseTemplate = Join-Path $TemplateDir "windows_release_x86_64.exe"
    $debugTemplate = Join-Path $TemplateDir "windows_debug_x86_64.exe"
    if ((Test-Path $releaseTemplate) -and (Test-Path $debugTemplate)) {
        Write-Host "Windows export templates already installed at $TemplateDir"
        return
    }
    if ($SkipTemplateDownload) {
        throw "Windows export templates are missing and -SkipTemplateDownload was used."
    }

    New-Item -ItemType Directory -Force -Path $TemplateDir | Out-Null
    Write-Host "Downloading Windows export templates from $TemplateUrl"
    if (Test-Path $TemplateZip) {
        Remove-Item $TemplateZip -Force
    }
    if (Test-Path $TemplateZipForExtract) {
        Remove-Item $TemplateZipForExtract -Force
    }
    $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
    if ($curl) {
        & $curl.Source -L $TemplateUrl --output $TemplateZip
        if ($LASTEXITCODE -ne 0) {
            throw "curl.exe failed while downloading export templates."
        }
    } else {
        Invoke-WebRequest -Uri $TemplateUrl -OutFile $TemplateZip
    }

    $extractDir = Join-Path $env:TEMP "godot_export_templates_4_6_2"
    if (Test-Path $extractDir) {
        Remove-Item -Recurse -Force $extractDir
    }
    Copy-Item $TemplateZip $TemplateZipForExtract -Force
    Expand-Archive -Path $TemplateZipForExtract -DestinationPath $extractDir -Force

    $templateSource = Get-ChildItem $extractDir -Directory | Select-Object -First 1
    if ($null -eq $templateSource) {
        throw "Could not find extracted export template folder."
    }
    Copy-Item (Join-Path $templateSource.FullName "*") $TemplateDir -Recurse -Force

    if (-not ((Test-Path $releaseTemplate) -and (Test-Path $debugTemplate))) {
        throw "Windows export templates were downloaded, but required template executables are still missing."
    }
}

function Find-InnoCompiler {
    $command = Get-Command ISCC.exe -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
    if ($command) {
        return $command
    }
    $candidates = @(
        "C:\\Program Files (x86)\\Inno Setup 6\\ISCC.exe",
        "C:\\Program Files\\Inno Setup 6\\ISCC.exe"
    )
    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) {
            return $candidate
        }
    }
    return $null
}

$godot = Find-GodotConsole
Write-Host "Refreshing generated monster database JSON"
& $godot --headless --path $ProjectRoot --script "tools/build_monster_database_json.gd"
if ($LASTEXITCODE -ne 0) {
    throw "Monster database JSON generation failed with exit code $LASTEXITCODE"
}

Ensure-WindowsExportTemplates

New-Item -ItemType Directory -Force -Path $PortableDir, $InstallerDir | Out-Null
if (Test-Path $ExePath) {
    Remove-Item $ExePath -Force
}
if (Test-Path ($ExePath + ".pck")) {
    Remove-Item ($ExePath + ".pck") -Force
}
if (Test-Path $ZipPath) {
    Remove-Item $ZipPath -Force
}

Write-Host "Exporting Windows test build to $ExePath"
& $godot --headless --path $ProjectRoot --export-release "Windows Desktop" $ExePath
if ($LASTEXITCODE -ne 0) {
    throw "Godot Windows export failed with exit code $LASTEXITCODE"
}
if (-not (Test-Path $ExePath)) {
    throw "Godot export finished without creating $ExePath"
}

Compress-Archive -Path (Join-Path $PortableDir "*") -DestinationPath $ZipPath -Force
Write-Host "Portable zip created at $ZipPath"

if (-not $SkipInstaller) {
    $iscc = Find-InnoCompiler
    if ($iscc) {
        Write-Host "Building installer with $iscc"
        & $iscc $InstallerScript
        if ($LASTEXITCODE -ne 0) {
            throw "Installer build failed with exit code $LASTEXITCODE"
        }
    } else {
        Write-Warning "Inno Setup compiler not found. Installer script is ready at $InstallerScript but was not compiled."
    }
}

Write-Host "Windows export workflow complete."
