param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Version,

    [Parameter(Mandatory = $true)]
    [ValidateRange(1, [int]::MaxValue)]
    [int]$VersionCode,

    [string]$Tag,
    [string]$ReleaseNotes,
    [string]$ReleaseNotesPath,
    [string]$TesterRepoPath = (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "spirit-stone-tester-builds"),
    [string]$GitHubRepo = "sogyboi/spirit-stone-tester-builds",

    [switch]$DryRun,
    [switch]$SkipSmokes,
    [switch]$SkipBuild,
    [switch]$WindowsOnly,
    [switch]$AndroidOnly,
    [switch]$ForceReupload,
    [switch]$KeepDraftOnFailure,
    [switch]$RequiredUpdate,

    [ValidateSet("all", "check", "smokes", "metadata", "build", "build-windows", "prepare-android", "build-android", "stage", "notes", "manifest", "publish", "verify")]
    [string]$Step = "all"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
if (-not $Tag -or $Tag.Trim() -eq "") {
    $Tag = "v$Version"
}
$Tag = $Tag.Trim()
$StageRoot = Join-Path $ProjectRoot ("build\release\v{0}" -f $Version)
$LogRoot = Join-Path $ProjectRoot "build\release\logs"
$LogPath = Join-Path $LogRoot ("publish_{0}_{1}.log" -f ($Version -replace '[^A-Za-z0-9_.-]', '_'), (Get-Date -Format "yyyyMMdd_HHmmss"))
$ReleasePageUrl = "https://github.com/$GitHubRepo/releases/tag/$Tag"
$DownloadBaseUrl = "https://github.com/$GitHubRepo/releases/download/$Tag"
$LatestManifestUrl = "https://github.com/$GitHubRepo/releases/latest/download/release_manifest.json"
$script:Utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false

$SelectedPlatforms = New-Object System.Collections.Generic.List[string]
if ($WindowsOnly -and $AndroidOnly) {
    throw "Use either -WindowsOnly or -AndroidOnly, not both."
}
if (-not $AndroidOnly) {
    $SelectedPlatforms.Add("windows")
}
if (-not $WindowsOnly) {
    $SelectedPlatforms.Add("android")
}
$script:PlannedStagedAssets = @()

$SecretValues = @()
foreach ($secretName in @("GH_TOKEN", "GITHUB_TOKEN")) {
    $secretValue = [Environment]::GetEnvironmentVariable($secretName)
    if (-not $secretValue) {
        $secretValue = [Environment]::GetEnvironmentVariable($secretName, "User")
    }
    if (-not $secretValue) {
        $secretValue = [Environment]::GetEnvironmentVariable($secretName, "Machine")
    }
    if ($secretValue) {
        $SecretValues += $secretValue
    }
}

function Protect-LogText {
    param([AllowNull()][object]$Value)
    $text = [string]$Value
    foreach ($secret in $script:SecretValues) {
        if ($secret) {
            $text = $text.Replace($secret, "[REDACTED]")
        }
    }
    $text = $text -replace '(?i)(gh[pousr]_|github_pat_)[A-Za-z0-9_]+', '[REDACTED_GITHUB_TOKEN]'
    $text = $text -replace '(?i)(Bearer\s+)[A-Za-z0-9._\-]+', '$1[REDACTED]'
    return $text
}

function Write-TextNoBom {
    param(
        [string]$Path,
        [AllowNull()][string]$Value
    )
    if ($null -eq $Value) {
        $Value = ""
    }
    [System.IO.File]::WriteAllText($Path, $Value, $script:Utf8NoBom)
}

function Write-LinesNoBom {
    param(
        [string]$Path,
        [string[]]$Lines
    )
    [System.IO.File]::WriteAllLines($Path, $Lines, $script:Utf8NoBom)
}

function Write-ReleaseLog {
    param(
        [ValidateSet("INFO", "WARN", "DRY", "OK")]
        [string]$Level,
        [string]$Message
    )
    $prefix = "[release:$Level]"
    $line = "$prefix $(Protect-LogText $Message)"
    Write-Host $line
    try {
        if (-not (Test-Path -LiteralPath $LogRoot)) {
            New-Item -ItemType Directory -Force -Path $LogRoot | Out-Null
        }
        Add-Content -LiteralPath $LogPath -Value $line -Encoding UTF8
    } catch {
        # Logging must not break the release workflow.
    }
}

function Assert-PathInsideProject {
    param([string]$Path)
    $fullPath = [System.IO.Path]::GetFullPath($Path)
    $fullRoot = [System.IO.Path]::GetFullPath($ProjectRoot)
    if (-not $fullPath.StartsWith($fullRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to operate on path outside project root: $fullPath"
    }
    return $fullPath
}

function Invoke-IfNotDryRun {
    param(
        [string]$Description,
        [scriptblock]$Action
    )
    if ($DryRun) {
        Write-ReleaseLog "DRY" $Description
        return $null
    }
    return & $Action
}

function Should-RunStep {
    param([string]$Name)
    return ($Step -eq "all" -or $Step -eq $Name)
}

function Find-GodotConsole {
    $desktop = [Environment]::GetFolderPath("Desktop")
    $candidates = @(
        (Join-Path $desktop "Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe")
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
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

function Invoke-External {
    param(
        [string]$FilePath,
        [string[]]$ArgumentList,
        [string]$FailureMessage
    )
    $renderedArgs = ($ArgumentList | ForEach-Object {
        if ($_ -match "\s") { '"' + $_ + '"' } else { $_ }
    }) -join " "
    Write-ReleaseLog "INFO" ("& {0} {1}" -f $FilePath, $renderedArgs)
    & $FilePath @ArgumentList
    if ($LASTEXITCODE -ne 0) {
        throw "$FailureMessage Exit code: $LASTEXITCODE"
    }
}

function ConvertTo-CommandLineArgument {
    param([string]$Argument)
    if ($null -eq $Argument) {
        return '""'
    }
    if ($Argument -notmatch '[\s"]') {
        return $Argument
    }
    return '"' + ($Argument -replace '"', '\"') + '"'
}

function Test-ApkLooksValid {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        return $false
    }
    $item = Get-Item -LiteralPath $Path
    if ($item.Length -le 1048576) {
        return $false
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    $zip = $null
    try {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($Path)
        $hasManifest = $false
        $hasClasses = $false
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName -eq "AndroidManifest.xml") {
                $hasManifest = $true
            } elseif ($entry.FullName -eq "classes.dex") {
                $hasClasses = $true
            }
            if ($hasManifest -and $hasClasses) {
                return $true
            }
        }
        return $false
    } catch {
        return $false
    } finally {
        if ($zip) {
            $zip.Dispose()
        }
    }
}

function Get-ChildProcessIds {
    param([int]$ParentProcessId)

    $children = @(Get-CimInstance Win32_Process -Filter "ParentProcessId=$ParentProcessId" -ErrorAction SilentlyContinue)
    foreach ($child in $children) {
        [int]$child.ProcessId
        Get-ChildProcessIds -ParentProcessId ([int]$child.ProcessId)
    }
}

function Stop-ProcessTreeSafe {
    param([int]$ProcessId)

    $ids = @(Get-ChildProcessIds -ParentProcessId $ProcessId)
    [array]::Reverse($ids)
    foreach ($id in $ids) {
        Stop-Process -Id $id -Force -ErrorAction SilentlyContinue
    }
    Stop-Process -Id $ProcessId -Force -ErrorAction SilentlyContinue
}

function Invoke-AndroidExportWithWatchdog {
    param(
        [string]$Godot,
        [string]$OutputPath
    )

    $arguments = @("--headless", "--path", $ProjectRoot, "--export-debug", "Android", $OutputPath)
    $renderedArgs = ($arguments | ForEach-Object {
        if ($_ -match "\s") { '"' + $_ + '"' } else { $_ }
    }) -join " "
    Write-ReleaseLog "INFO" ("& {0} {1}" -f $Godot, $renderedArgs)

    if (Test-Path -LiteralPath $OutputPath) {
        Remove-Item -LiteralPath $OutputPath -Force
    }

    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $Godot
    $startInfo.WorkingDirectory = $ProjectRoot
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.Arguments = (($arguments | ForEach-Object { ConvertTo-CommandLineArgument $_ }) -join " ")

    $process = [System.Diagnostics.Process]::new()
    $process.StartInfo = $startInfo
    if (-not $process.Start()) {
        throw "Android debug export failed. Could not start Godot."
    }

    $lastLength = -1
    $stableSince = $null
    $sawApk = $false
    $started = Get-Date
    $stableSecondsRequired = 25
    $maxSeconds = 900

    while (-not $process.HasExited) {
        Start-Sleep -Seconds 2
        $elapsed = ((Get-Date) - $started).TotalSeconds
        if (Test-Path -LiteralPath $OutputPath) {
            $item = Get-Item -LiteralPath $OutputPath
            if (-not $sawApk) {
                $sawApk = $true
                Write-ReleaseLog "INFO" ("Android APK appeared ({0:n0} bytes); waiting for it to stabilize." -f $item.Length)
            }
            if ($item.Length -eq $lastLength) {
                if (-not $stableSince) {
                    $stableSince = Get-Date
                }
            } else {
                $lastLength = $item.Length
                $stableSince = $null
            }

            if ($stableSince -and ((Get-Date) - $stableSince).TotalSeconds -ge $stableSecondsRequired -and (Test-ApkLooksValid $OutputPath)) {
                Write-ReleaseLog "WARN" "Android APK is valid and stable, but Godot has not exited; stopping the stuck export tail and accepting the APK."
                Stop-ProcessTreeSafe -ProcessId $process.Id
                $process.Dispose()
                Write-ReleaseLog "OK" "Android debug APK validated after export watchdog."
                return
            }
        }

        if ($elapsed -ge $maxSeconds) {
            Stop-ProcessTreeSafe -ProcessId $process.Id
            $process.Dispose()
            if (Test-ApkLooksValid $OutputPath) {
                Write-ReleaseLog "WARN" "Android export hit the watchdog timeout, but the APK validates; accepting the APK."
                return
            }
            throw "Android debug export timed out before creating a valid APK."
        }
    }

    $exitCode = $process.ExitCode
    $process.Dispose()
    if ($exitCode -ne 0) {
        throw "Android debug export failed. Exit code: $exitCode"
    }
    if (-not (Test-ApkLooksValid $OutputPath)) {
        throw "Android export finished without creating a valid APK at $OutputPath"
    }
    Write-ReleaseLog "OK" "Android debug APK validated."
}

function Get-GitHubToken {
    $token = [Environment]::GetEnvironmentVariable("GH_TOKEN")
    if (-not $token) {
        $token = [Environment]::GetEnvironmentVariable("GH_TOKEN", "User")
    }
    if (-not $token) {
        $token = [Environment]::GetEnvironmentVariable("GH_TOKEN", "Machine")
    }
    if (-not $token) {
        $token = [Environment]::GetEnvironmentVariable("GITHUB_TOKEN")
    }
    if (-not $token) {
        $token = [Environment]::GetEnvironmentVariable("GITHUB_TOKEN", "User")
    }
    if (-not $token) {
        $token = [Environment]::GetEnvironmentVariable("GITHUB_TOKEN", "Machine")
    }
    if (-not $token) {
        throw "Set GH_TOKEN or GITHUB_TOKEN before publishing."
    }
    return $token
}

function Get-CurlExe {
    $curl = Get-Command curl.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $curl) {
        throw "curl.exe is required for GitHub API calls."
    }
    return $curl.Source
}

function Invoke-GitHubApi {
    param(
        [ValidateSet("GET", "POST", "PATCH", "PUT", "DELETE")]
        [string]$Method,
        [string]$Url,
        [AllowNull()][object]$Body,
        [int[]]$OkStatus = @(200),
        [int[]]$AllowedStatus = @()
    )

    $curl = Get-CurlExe
    $token = Get-GitHubToken
    $responsePath = [System.IO.Path]::GetTempFileName()
    $bodyPath = $null
    try {
        $args = @(
            "--silent", "--show-error", "--http1.1",
            "--connect-timeout", "15",
            "--max-time", "300",
            "--request", $Method,
            "--output", $responsePath,
            "--write-out", "%{http_code}",
            "--header", "Authorization: Bearer $token",
            "--header", "Accept: application/vnd.github+json",
            "--header", "X-GitHub-Api-Version: 2022-11-28",
            "--header", "User-Agent: spirit-stone-release-engine"
        )
        if ($null -ne $Body) {
            $bodyPath = [System.IO.Path]::GetTempFileName()
            Write-TextNoBom $bodyPath ($Body | ConvertTo-Json -Depth 20)
            $args += @("--header", "Content-Type: application/json", "--data-binary", "@$bodyPath")
        }
        $args += $Url
        Write-ReleaseLog "INFO" ("curl.exe {0} {1}" -f $Method, $Url)
        $statusText = & $curl @args
        if ($LASTEXITCODE -ne 0) {
            throw "curl.exe failed while calling $Url. Exit code: $LASTEXITCODE"
        }
        $statusCode = [int]([string]$statusText).Trim()
        $responseText = ""
        if (Test-Path -LiteralPath $responsePath) {
            $responseText = Get-Content -LiteralPath $responsePath -Raw
        }
        if (($OkStatus -notcontains $statusCode) -and ($AllowedStatus -notcontains $statusCode)) {
            $safeBody = Protect-LogText $responseText
            throw "GitHub API $Method $Url returned HTTP $statusCode. $safeBody"
        }
        if ($responseText.Trim() -eq "") {
            return @{ status = $statusCode; body = $null }
        }
        return @{ status = $statusCode; body = ($responseText | ConvertFrom-Json) }
    } finally {
        Remove-Item -LiteralPath $responsePath -Force -ErrorAction SilentlyContinue
        if ($bodyPath) {
            Remove-Item -LiteralPath $bodyPath -Force -ErrorAction SilentlyContinue
        }
    }
}

function Upload-GitHubAsset {
    param(
        [string]$UploadUrl,
        [string]$AssetPath
    )

    $curl = Get-CurlExe
    $token = Get-GitHubToken
    $assetName = [System.IO.Path]::GetFileName($AssetPath)
    $encodedName = [System.Uri]::EscapeDataString($assetName)
    $uploadEndpoint = ($UploadUrl -replace "\{\?name,label\}$", "") + "?name=$encodedName"
    $responsePath = [System.IO.Path]::GetTempFileName()
    try {
        $args = @(
            "--silent", "--show-error", "--http1.1",
            "--connect-timeout", "15",
            "--max-time", "3600",
            "--request", "POST",
            "--output", $responsePath,
            "--write-out", "%{http_code}",
            "--header", "Authorization: Bearer $token",
            "--header", "Accept: application/vnd.github+json",
            "--header", "X-GitHub-Api-Version: 2022-11-28",
            "--header", "User-Agent: spirit-stone-release-engine",
            "--header", "Expect:",
            "--header", "Content-Type: application/octet-stream",
            "--data-binary", "@$AssetPath",
            $uploadEndpoint
        )
        Write-ReleaseLog "INFO" "Uploading $assetName"
        $statusText = & $curl @args
        if ($LASTEXITCODE -ne 0) {
            throw "curl.exe failed while uploading $assetName. Exit code: $LASTEXITCODE"
        }
        $statusCode = [int]([string]$statusText).Trim()
        $responseText = Get-Content -LiteralPath $responsePath -Raw
        if ($statusCode -ne 201) {
            throw "Asset upload failed for $assetName with HTTP $statusCode. $(Protect-LogText $responseText)"
        }
        return ($responseText | ConvertFrom-Json)
    } finally {
        Remove-Item -LiteralPath $responsePath -Force -ErrorAction SilentlyContinue
    }
}

function Validate-Inputs {
    if ($Version.Trim() -eq "") {
        throw "Version cannot be empty."
    }
    if ($GitHubRepo -notmatch "^[^/\s]+/[^/\s]+$") {
        throw "GitHubRepo must look like owner/repo."
    }
    if ($ReleaseNotesPath -and -not (Test-Path -LiteralPath $ReleaseNotesPath)) {
        throw "ReleaseNotesPath does not exist: $ReleaseNotesPath"
    }
    if (Test-Path -LiteralPath $TesterRepoPath) {
        $remoteUrl = git -C $TesterRepoPath remote get-url origin 2>$null
        if ($LASTEXITCODE -eq 0 -and $remoteUrl -and $remoteUrl -notmatch [Regex]::Escape($GitHubRepo)) {
            Write-ReleaseLog "WARN" "Tester repo origin '$remoteUrl' does not visibly match GitHubRepo '$GitHubRepo'."
        }
    } else {
        Write-ReleaseLog "WARN" "TesterRepoPath does not exist yet: $TesterRepoPath"
    }
}

function Get-RegexValue {
    param(
        [string]$Path,
        [string]$Pattern
    )
    if (-not (Test-Path -LiteralPath $Path)) {
        return ""
    }
    $match = Select-String -LiteralPath $Path -Pattern $Pattern -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($match -and $match.Line -match $Pattern) {
        return $Matches[1]
    }
    return ""
}

function Set-RegexValue {
    param(
        [string]$Path,
        [string]$Pattern,
        [string]$Replacement,
        [string]$Description
    )
    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Missing file for metadata update: $Path"
    }
    Invoke-IfNotDryRun "Would update $Description in $Path" {
        $content = Get-Content -LiteralPath $Path -Raw
        $regex = [System.Text.RegularExpressions.Regex]::new($Pattern)
        if (-not $regex.IsMatch($content)) {
            throw "Could not find $Description in $Path"
        }
        $evaluator = [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $Replacement }
        $updated = $regex.Replace($content, $evaluator, 1)
        Write-TextNoBom $Path $updated
    } | Out-Null
}

function Convert-ToWindowsFileVersion {
    $numbers = [regex]::Matches($Version, "\d+") | ForEach-Object { $_.Value }
    $parts = New-Object System.Collections.Generic.List[string]
    foreach ($number in $numbers) {
        if ($parts.Count -lt 4) {
            [void]$parts.Add($number)
        }
    }
    while ($parts.Count -lt 4) {
        [void]$parts.Add("0")
    }
    return ($parts.ToArray() -join ".")
}

function Get-AndroidSigningState {
    $exportPresets = Join-Path $ProjectRoot "export_presets.cfg"
    $releaseKey = Get-RegexValue -Path $exportPresets -Pattern 'keystore/release="([^"]*)"'
    $releaseUser = Get-RegexValue -Path $exportPresets -Pattern 'keystore/release_user="([^"]*)"'
    $releasePassword = Get-RegexValue -Path $exportPresets -Pattern 'keystore/release_password="([^"]*)"'
    if ($releaseKey -and $releaseUser -and $releasePassword) {
        return "release"
    }
    return "debug"
}

function Test-AndroidDebugSigningConfigured {
    $exportPresets = Join-Path $ProjectRoot "export_presets.cfg"
    $debugKey = Get-RegexValue -Path $exportPresets -Pattern 'keystore/debug="([^"]*)"'
    $debugUser = Get-RegexValue -Path $exportPresets -Pattern 'keystore/debug_user="([^"]*)"'
    $debugPassword = Get-RegexValue -Path $exportPresets -Pattern 'keystore/debug_password="([^"]*)"'
    return [bool]($debugKey -and $debugUser -and $debugPassword -and (Test-Path -LiteralPath $debugKey))
}

function Assert-AndroidStableTesterSigning {
    $envKey = [Environment]::GetEnvironmentVariable("SPIRIT_STONE_ANDROID_KEYSTORE", "Process")
    $envUser = [Environment]::GetEnvironmentVariable("SPIRIT_STONE_ANDROID_KEYSTORE_USER", "Process")
    $envPassword = [Environment]::GetEnvironmentVariable("SPIRIT_STONE_ANDROID_KEYSTORE_PASSWORD", "Process")
    if (-not $envKey) { $envKey = [Environment]::GetEnvironmentVariable("SPIRIT_STONE_ANDROID_KEYSTORE", "User") }
    if (-not $envUser) { $envUser = [Environment]::GetEnvironmentVariable("SPIRIT_STONE_ANDROID_KEYSTORE_USER", "User") }
    if (-not $envPassword) { $envPassword = [Environment]::GetEnvironmentVariable("SPIRIT_STONE_ANDROID_KEYSTORE_PASSWORD", "User") }
    $envSigning = [bool]($envKey -and $envUser -and $envPassword)
    $presetSigning = (Get-AndroidSigningState) -eq "release"
    $debugSigning = Test-AndroidDebugSigningConfigured
    Write-ReleaseLog "INFO" ("Android stable tester signing env: {0}" -f ($(if ($envSigning) { "present" } else { "missing" })))
    Write-ReleaseLog "INFO" ("Android export preset release signing: {0}" -f ($(if ($presetSigning) { "present" } else { "missing" })))
    Write-ReleaseLog "INFO" ("Android debug tester keystore: {0}" -f ($(if ($debugSigning) { "present" } else { "missing" })))
    if (-not ($envSigning -or $presetSigning -or $debugSigning)) {
        throw "Android tester build requires signing configuration. Set SPIRIT_STONE_ANDROID_KEYSTORE, SPIRIT_STONE_ANDROID_KEYSTORE_USER, and SPIRIT_STONE_ANDROID_KEYSTORE_PASSWORD outside the repo, configure release signing in export_presets.cfg, or keep the Godot debug keystore configured for debug tester exports."
    }
}

function Show-SetupReport {
    $godotState = "missing"
    try {
        $godotState = Find-GodotConsole
    } catch {
        $godotState = $_.Exception.Message
    }
    $curlState = "missing"
    try {
        $curlState = Get-CurlExe
    } catch {
        $curlState = $_.Exception.Message
    }
    $tokenState = "missing"
    foreach ($tokenName in @("GH_TOKEN", "GITHUB_TOKEN")) {
        foreach ($scope in @("Process", "User", "Machine")) {
            if ([Environment]::GetEnvironmentVariable($tokenName, $scope)) {
                $tokenState = "present"
                break
            }
        }
        if ($tokenState -eq "present") { break }
    }
    $dirty = "unknown"
    $git = Get-Command git.exe -ErrorAction SilentlyContinue
    if ($git) {
        $status = & $git.Source -C $ProjectRoot status --short 2>$null
        if ($LASTEXITCODE -eq 0) {
            $dirty = if (@($status).Count -gt 0) { "dirty ($(@($status).Count) changed paths)" } else { "clean" }
        }
    }
    Write-ReleaseLog "INFO" "Godot: $godotState"
    Write-ReleaseLog "INFO" "curl.exe: $curlState"
    Write-ReleaseLog "INFO" "GitHub token: $tokenState"
    Write-ReleaseLog "INFO" "Worktree: $dirty"
    Write-ReleaseLog "INFO" "Android signing mode: $(Get-AndroidSigningState)"
    Write-ReleaseLog "INFO" ("Android debug tester keystore: {0}" -f ($(if (Test-AndroidDebugSigningConfigured) { "present" } else { "missing" })))
    Write-ReleaseLog "INFO" "Tester repo path: $TesterRepoPath"
    Write-ReleaseLog "OK" "Setup check complete."
}

function Update-ReleaseMetadata {
    $projectFile = Join-Path $ProjectRoot "project.godot"
    $exportFile = Join-Path $ProjectRoot "export_presets.cfg"
    $updateFile = Join-Path $ProjectRoot "data\update\update_config.json"
    $noticeFile = Join-Path $ProjectRoot "data\notices\notice_feed.json"
    $exampleFile = Join-Path $ProjectRoot "release_manifest.example.json"
    $mainMenuFile = Join-Path $ProjectRoot "scripts\main_menu_ida_reconstruction.gd"
    $fileVersion = Convert-ToWindowsFileVersion

    Set-RegexValue $projectFile 'config/version="[^"]*"' "config/version=`"$Version`"" "project version"
    Set-RegexValue $exportFile 'version/code=\d+' "version/code=$VersionCode" "Android version code"
    Set-RegexValue $exportFile 'version/name="[^"]*"' "version/name=`"$Version`"" "Android version name"
    Set-RegexValue $exportFile 'application/file_version="[^"]*"' "application/file_version=`"$fileVersion`"" "Windows file version"
    Set-RegexValue $exportFile 'application/product_version="[^"]*"' "application/product_version=`"$Version`"" "Windows product version"
    Set-RegexValue $mainMenuFile 'const UPDATE_DEFAULT_VERSION := "[^"]*"' "const UPDATE_DEFAULT_VERSION := `"$Version`"" "MainMenu default update version"
    Set-RegexValue $mainMenuFile 'const UPDATE_DEFAULT_VERSION_CODE := \d+' "const UPDATE_DEFAULT_VERSION_CODE := $VersionCode" "MainMenu default update version code"

    Invoke-IfNotDryRun "Would update updater config JSON" {
        $config = Get-Content -LiteralPath $updateFile -Raw | ConvertFrom-Json
        $config.current_version = $Version
        $config.current_version_code = $VersionCode
        $config.manifest_url = $LatestManifestUrl
        $config.release_page_url = "https://github.com/$GitHubRepo/releases"
        Write-TextNoBom $updateFile ($config | ConvertTo-Json -Depth 20)
    } | Out-Null

    Invoke-IfNotDryRun "Would update release manifest example" {
        $example = [ordered]@{
            schema = 1
            latest_version = $Version
            latest_version_code = $VersionCode
            required = [bool]$RequiredUpdate
            release_page_url = $ReleasePageUrl
            notes = @(Convert-NotesToManifestLines (Get-ReleaseNotesText))
            platforms = [ordered]@{
                android = [ordered]@{
                    artifact = "SpiritStone-android-v$Version.apk"
                    url = "$DownloadBaseUrl/SpiritStone-android-v$Version.apk"
                    sha256 = "<apk-sha256>"
                }
                windows = [ordered]@{
                    artifact = "SpiritStone-windows-v$Version.zip"
                    url = "$DownloadBaseUrl/SpiritStone-windows-v$Version.zip"
                    sha256 = "<zip-sha256>"
                }
            }
        }
        Write-TextNoBom $exampleFile ($example | ConvertTo-Json -Depth 20)
    } | Out-Null

    Invoke-IfNotDryRun "Would add or update Notice patch note" {
        $feed = Get-Content -LiteralPath $noticeFile -Raw | ConvertFrom-Json
        $noticeId = "v$Version"
        $displayVersion = "v" + (($Version -replace "-alpha$", " Alpha") -replace "-", " ")
        $notesText = Get-ReleaseNotesText
        $titleVersion = (($Version -replace "-alpha$", " Alpha") -replace "-", " ")
        $notice = [pscustomobject][ordered]@{
            id = $noticeId
            version = $displayVersion
            date = (Get-Date -Format "yyyy.MM.dd")
            category = "Patch Notes"
            title = "$titleVersion Tester Update"
            summary = "Tester build $Version is ready with updated APK, Windows package, manifest, and release notes."
            highlight = "major"
            pinned = $true
            body_md = $notesText
        }
        $existing = @($feed.notices | Where-Object { $_.id -ne $noticeId })
        foreach ($entry in $existing) {
            if ($entry.PSObject.Properties.Name -contains "pinned") {
                $entry.pinned = $false
            }
        }
        $feed.notices = @($notice) + $existing
        Write-TextNoBom $noticeFile ($feed | ConvertTo-Json -Depth 40)
    } | Out-Null

    Write-ReleaseLog "OK" "Release metadata aligned for $Version ($VersionCode)."
}

function Invoke-SmokeTests {
    if ($SkipSmokes) {
        Write-ReleaseLog "WARN" "Skipping smoke tests by request."
        return
    }
    $godot = Find-GodotConsole
    $smokes = @(
        "tools/notice_menu_patch_notes_smoke.gd",
        "tools/notice_update_center_smoke.gd",
        "tools/system_integrity_probe.gd",
        "tools/option_push_notifications_smoke.gd"
    )
    foreach ($smoke in $smokes) {
        Invoke-IfNotDryRun "Would run smoke: $smoke" {
            Invoke-External $godot @("--headless", "--path", $ProjectRoot, "--script", $smoke) "Smoke failed: $smoke"
        } | Out-Null
    }
}

function Invoke-BuildWindows {
    if ($SkipBuild) {
        Write-ReleaseLog "WARN" "Skipping Windows build by request."
        return
    }
    $windowsHelper = Join-Path $PSScriptRoot "export_windows_test.ps1"
    if (-not (Test-Path -LiteralPath $windowsHelper)) {
        throw "Missing Windows helper: $windowsHelper"
    }
    Invoke-IfNotDryRun "Would run Windows export helper" {
        Invoke-External "powershell.exe" @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $windowsHelper, "-SkipInstaller") "Windows export helper failed."
    } | Out-Null
}

function Invoke-PrepareAndroid {
    $androidHelper = Join-Path $PSScriptRoot "install_android_notification_custom_build.ps1"
    if (-not (Test-Path -LiteralPath $androidHelper)) {
        throw "Missing Android helper: $androidHelper"
    }
    Invoke-IfNotDryRun "Would prepare Android custom build" {
        Invoke-External "powershell.exe" @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $androidHelper) "Android custom-build helper failed."
    } | Out-Null
}

function Invoke-BuildAndroid {
    if ($SkipBuild) {
        Write-ReleaseLog "WARN" "Skipping Android build by request."
        return
    }
    $godot = Find-GodotConsole
    $androidOut = Join-Path $ProjectRoot ("build\android\SpiritStone-android-v{0}.apk" -f $Version)
    Invoke-IfNotDryRun "Would export Android debug APK" {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $androidOut) | Out-Null
        Assert-AndroidStableTesterSigning
        Invoke-PrepareAndroid
        Invoke-AndroidExportWithWatchdog $godot $androidOut
    } | Out-Null
}

function Invoke-Builds {
    if ($SelectedPlatforms.Contains("windows")) {
        Invoke-BuildWindows
    }
    if ($SelectedPlatforms.Contains("android")) {
        Invoke-BuildAndroid
    }
}

function Initialize-Stage {
    $fullStageRoot = Assert-PathInsideProject $StageRoot
    Invoke-IfNotDryRun "Would clean staging directory: $fullStageRoot" {
        if (Test-Path -LiteralPath $fullStageRoot) {
            Remove-Item -LiteralPath $fullStageRoot -Recurse -Force
        }
        New-Item -ItemType Directory -Force -Path $fullStageRoot | Out-Null
    } | Out-Null
}

function Copy-ReleaseArtifact {
    param(
        [string]$SourcePath,
        [string]$DestinationName,
        [switch]$Optional
    )
    $destination = Join-Path $StageRoot $DestinationName
    if (-not (Test-Path -LiteralPath $SourcePath)) {
        if ($DryRun) {
            Write-ReleaseLog "DRY" "Would require artifact before staging: $SourcePath"
            return $destination
        }
        if ($Optional) {
            Write-ReleaseLog "WARN" "Optional artifact missing: $SourcePath"
            return $null
        }
        throw "Required artifact missing: $SourcePath"
    }
    Invoke-IfNotDryRun "Would stage $SourcePath as $DestinationName" {
        Copy-Item -LiteralPath $SourcePath -Destination $destination -Force
    } | Out-Null
    return $destination
}

function Stage-Artifacts {
    Initialize-Stage
    $staged = New-Object System.Collections.Generic.List[object]

    if ($SelectedPlatforms.Contains("windows")) {
        $zipSource = Join-Path $ProjectRoot "build\windows\SpiritStoneRemake-portable.zip"
        $exeSource = Join-Path $ProjectRoot "build\windows\portable\SpiritStoneRemake.exe"
        $pckSource = Join-Path $ProjectRoot "build\windows\portable\SpiritStoneRemake.pck"
        $zipName = "SpiritStone-windows-v$Version.zip"
        $exeName = "SpiritStoneRemake-v$Version.exe"
        $pckName = "SpiritStoneRemake-v$Version.pck"
        $zipPath = Copy-ReleaseArtifact $zipSource $zipName
        if ($zipPath) {
            $staged.Add([pscustomobject]@{ platform = "windows"; path = $zipPath; name = $zipName; primary = $true })
        }
        $exePath = Copy-ReleaseArtifact $exeSource $exeName -Optional
        if ($exePath) {
            $staged.Add([pscustomobject]@{ platform = "windows_exe"; path = $exePath; name = $exeName; primary = $false })
        }
        $pckPath = Copy-ReleaseArtifact $pckSource $pckName -Optional
        if ($pckPath) {
            $staged.Add([pscustomobject]@{ platform = "windows_pck"; path = $pckPath; name = $pckName; primary = $false })
        }
    }

    if ($SelectedPlatforms.Contains("android")) {
        $preferredApk = Join-Path $ProjectRoot ("build\android\SpiritStone-android-v{0}.apk" -f $Version)
        $fallbackApk = Join-Path $ProjectRoot "build\android\spirit-stone-remake-debug.apk"
        $apkSource = if (Test-Path -LiteralPath $preferredApk) { $preferredApk } else { $fallbackApk }
        $apkName = "SpiritStone-android-v$Version.apk"
        $apkPath = Copy-ReleaseArtifact $apkSource $apkName
        if ($apkPath) {
            $staged.Add([pscustomobject]@{ platform = "android"; path = $apkPath; name = $apkName; primary = $true })
        }
    }

    $stagedPath = Join-Path $StageRoot "staged_assets.json"
    $script:PlannedStagedAssets = $staged.ToArray()
    Invoke-IfNotDryRun "Would write staged asset index" {
        Write-TextNoBom $stagedPath ($staged | ConvertTo-Json -Depth 5)
    } | Out-Null
    Write-ReleaseLog "OK" "Staged release assets under $StageRoot"
}

function Get-ReleaseNotesText {
    if ($ReleaseNotes -and $ReleaseNotes.Trim() -ne "") {
        return $ReleaseNotes.Trim()
    }
    if ($ReleaseNotesPath) {
        return (Get-Content -LiteralPath $ReleaseNotesPath -Raw).Trim()
    }
    $platformText = ($SelectedPlatforms | ForEach-Object { "- $($_): tester package included." }) -join [Environment]::NewLine
    $requiredText = if ($RequiredUpdate) { "Yes" } else { "No" }
    return @"
Spirit Stone Remake v$Version tester release

- Version code: $VersionCode
- Required update: $requiredText
$platformText
"@.Trim()
}

function Write-ReleaseNotes {
    $notesText = Get-ReleaseNotesText
    $notesPath = Join-Path $StageRoot ("release_notes_v{0}.md" -f $Version)
    Invoke-IfNotDryRun "Would write release notes: $notesPath" {
        New-Item -ItemType Directory -Force -Path $StageRoot | Out-Null
        Write-TextNoBom $notesPath $notesText
    } | Out-Null
    Write-ReleaseLog "OK" "Release notes ready."
}

function Read-StagedAssets {
    if ($script:PlannedStagedAssets.Count -gt 0) {
        return @($script:PlannedStagedAssets)
    }

    $stagedPath = Join-Path $StageRoot "staged_assets.json"
    if (Test-Path -LiteralPath $stagedPath) {
        $assets = Get-Content -LiteralPath $stagedPath -Raw | ConvertFrom-Json
        if ($null -eq $assets) {
            return @()
        }
        if ($assets -is [array]) {
            return $assets
        }
        return @($assets)
    }

    $assets = @()
    foreach ($platform in $SelectedPlatforms) {
        $pattern = if ($platform -eq "windows") { "SpiritStone-windows-v$Version.zip" } else { "SpiritStone-android-v$Version.apk" }
        $path = Join-Path $StageRoot $pattern
        if (Test-Path -LiteralPath $path) {
            $assets += [pscustomobject]@{ platform = $platform; path = $path; name = $pattern; primary = $true }
        }
    }
    return $assets
}

function New-AssetHashRecord {
    param([string]$Path)
    $hash = Get-FileHash -LiteralPath $Path -Algorithm SHA256
    return [pscustomobject]@{
        name = [System.IO.Path]::GetFileName($Path)
        path = $Path
        sha256 = $hash.Hash.ToLowerInvariant()
    }
}

function Convert-NotesToManifestLines {
    param([string]$NotesText)
    $lines = $NotesText -split "\r?\n" |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -ne "" } |
        Select-Object -First 12
    if (-not $lines) {
        return @("Spirit Stone Remake v$Version tester release.")
    }
    return @($lines)
}

function Write-ManifestAndHashes {
    $assets = @(Read-StagedAssets)
    if ($assets.Count -eq 0) {
        if ($DryRun) {
            Write-ReleaseLog "DRY" "Would generate release_manifest.json and SHA256SUMS.txt after staging assets."
            return
        }
        throw "No staged assets found under $StageRoot. Run -Step Stage first or skip dry-run."
    }
    if ($DryRun) {
        $assetNames = ($assets | ForEach-Object { $_.name }) -join ", "
        Write-ReleaseLog "DRY" "Would generate release_manifest.json and SHA256SUMS.txt for: $assetNames"
        return
    }

    $notesText = Get-ReleaseNotesText
    $hashes = @{}
    foreach ($asset in $assets) {
        $hashes[$asset.name] = New-AssetHashRecord $asset.path
    }

    $platforms = [ordered]@{}
    foreach ($asset in $assets | Where-Object { $_.primary }) {
        $platforms[$asset.platform] = [ordered]@{
            artifact = $asset.name
            url = "$DownloadBaseUrl/$([System.Uri]::EscapeDataString($asset.name))"
            sha256 = $hashes[$asset.name].sha256
        }
    }

    $manifest = [ordered]@{
        schema = 1
        latest_version = $Version
        latest_version_code = $VersionCode
        required = [bool]$RequiredUpdate
        release_page_url = $ReleasePageUrl
        notes = @(Convert-NotesToManifestLines $notesText)
        platforms = $platforms
    }

    $manifestPath = Join-Path $StageRoot "release_manifest.json"
    Invoke-IfNotDryRun "Would write release manifest: $manifestPath" {
        Write-TextNoBom $manifestPath ($manifest | ConvertTo-Json -Depth 20)
    } | Out-Null

    $hashFiles = @($assets | ForEach-Object { $_.path })
    $notesPath = Join-Path $StageRoot ("release_notes_v{0}.md" -f $Version)
    if (Test-Path -LiteralPath $notesPath) {
        $hashFiles += $notesPath
    }
    if (-not $DryRun -and (Test-Path -LiteralPath $manifestPath)) {
        $hashFiles += $manifestPath
    }

    $shaPath = Join-Path $StageRoot "SHA256SUMS.txt"
    Invoke-IfNotDryRun "Would write SHA256SUMS: $shaPath" {
        $lines = foreach ($file in $hashFiles) {
            $hash = Get-FileHash -LiteralPath $file -Algorithm SHA256
            "{0}  {1}" -f $hash.Hash.ToLowerInvariant(), [System.IO.Path]::GetFileName($file)
        }
        Write-LinesNoBom $shaPath $lines
    } | Out-Null

    Write-ReleaseLog "OK" "Manifest and SHA256SUMS generated."
}

function Get-UploadFileList {
    $assets = @(Read-StagedAssets | ForEach-Object { $_.path })
    $supportFiles = @(
        (Join-Path $StageRoot "release_manifest.json"),
        (Join-Path $StageRoot "SHA256SUMS.txt"),
        (Join-Path $StageRoot ("release_notes_v{0}.md" -f $Version))
    )
    $files = @($assets + $supportFiles) | Where-Object { Test-Path -LiteralPath $_ }
    if ($files.Count -eq 0) {
        throw "No upload files found in $StageRoot."
    }
    return $files
}

function ConvertTo-Base64Utf8 {
    param([string]$Text)
    return [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-TesterReadmeSection {
    $notes = Convert-NotesToManifestLines (Get-ReleaseNotesText)
    $noteText = ($notes | ForEach-Object { "- $_" }) -join [Environment]::NewLine
    return @"
<!-- SPIRIT_STONE_RELEASE_TOOL:START -->
# Spirit Stone Tester Build

Latest tester release: $Tag

- Version: $Version
- Version code: $VersionCode
- Release page: $ReleasePageUrl
- Android APK: $DownloadBaseUrl/SpiritStone-android-v$Version.apk
- Windows ZIP: $DownloadBaseUrl/SpiritStone-windows-v$Version.zip
- Public updater manifest: $LatestManifestUrl

$noteText
<!-- SPIRIT_STONE_RELEASE_TOOL:END -->
"@.Trim()
}

function Update-TesterReadme {
    if ($DryRun) {
        Write-ReleaseLog "DRY" "Would update tester repo README through GitHub contents API."
        return
    }
    $apiBase = "https://api.github.com/repos/$GitHubRepo"
    $readmeResult = Invoke-GitHubApi -Method GET -Url "$apiBase/contents/README.md" -OkStatus @(200) -AllowedStatus @(404)
    $oldText = ""
    $sha = $null
    if ($readmeResult.status -eq 200 -and $readmeResult.body) {
        $sha = $readmeResult.body.sha
        $encoded = [string]$readmeResult.body.content
        $encoded = ($encoded -replace "\s", "")
        if ($encoded -ne "") {
            $oldText = [System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($encoded))
        }
    }
    $section = Get-TesterReadmeSection
    $pattern = "(?s)<!-- SPIRIT_STONE_RELEASE_TOOL:START -->.*?<!-- SPIRIT_STONE_RELEASE_TOOL:END -->"
    if ($oldText -match $pattern) {
        $newText = [regex]::Replace($oldText, $pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $section }, 1)
    } elseif ($oldText.Trim() -ne "") {
        $newText = $section + [Environment]::NewLine + [Environment]::NewLine + $oldText.TrimEnd()
    } else {
        $newText = $section + [Environment]::NewLine
    }
    $body = [ordered]@{
        message = "Update tester build notes for $Tag"
        content = ConvertTo-Base64Utf8 $newText
    }
    if ($sha) {
        $body.sha = $sha
    }
    Invoke-GitHubApi -Method PUT -Url "$apiBase/contents/README.md" -Body $body -OkStatus @(200, 201) | Out-Null
    Write-ReleaseLog "OK" "Tester README updated."
}

function Publish-Release {
    if ($DryRun) {
        $files = @(Read-StagedAssets | ForEach-Object { $_.name })
        $files += @("release_manifest.json", "SHA256SUMS.txt", "release_notes.md")
        Write-ReleaseLog "DRY" "Would publish $($files.Count) file(s) to $GitHubRepo release $Tag."
        return
    }

    $notes = Get-ReleaseNotesText
    $apiBase = "https://api.github.com/repos/$GitHubRepo"
    $createdDraft = $false
    $release = $null
    try {
        $existing = Invoke-GitHubApi -Method GET -Url "$apiBase/releases/tags/$Tag" -OkStatus @(200) -AllowedStatus @(404)
        if ($existing.status -eq 404) {
            Write-ReleaseLog "INFO" "Creating draft release $Tag."
            $body = [ordered]@{
                tag_name = $Tag
                name = "Spirit Stone Remake $Version"
                body = $notes
                draft = $true
                prerelease = $false
            }
            $release = (Invoke-GitHubApi -Method POST -Url "$apiBase/releases" -Body $body -OkStatus @(201)).body
            $createdDraft = $true
        } else {
            $release = $existing.body
            Write-ReleaseLog "INFO" "Using existing release $Tag."
            $patchBody = [ordered]@{
                name = "Spirit Stone Remake $Version"
                body = $notes
                prerelease = $false
            }
            Invoke-GitHubApi -Method PATCH -Url "$apiBase/releases/$($release.id)" -Body $patchBody -OkStatus @(200) | Out-Null
            $release = (Invoke-GitHubApi -Method GET -Url "$apiBase/releases/tags/$Tag" -OkStatus @(200)).body
        }

        $assets = (Invoke-GitHubApi -Method GET -Url "$apiBase/releases/$($release.id)/assets?per_page=100" -OkStatus @(200)).body
        $uploadFiles = @(Get-UploadFileList)
        foreach ($file in $uploadFiles) {
            $name = [System.IO.Path]::GetFileName($file)
            $existingAsset = @($assets | Where-Object { $_.name -eq $name } | Select-Object -First 1)
            if ($existingAsset.Count -gt 0) {
                $localSha = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
                $remoteDigest = ""
                if ($existingAsset[0].PSObject.Properties.Name -contains "digest") {
                    $remoteDigest = [string]$existingAsset[0].digest
                }
                if ($remoteDigest -and ($remoteDigest.ToLowerInvariant().Contains($localSha))) {
                    Write-ReleaseLog "OK" "Asset already exists with matching SHA256: $name"
                    continue
                }
                if (-not $ForceReupload) {
                    throw "Release asset already exists and no matching SHA256 digest was available: $name. Re-run with -ForceReupload to replace it."
                }
                Write-ReleaseLog "INFO" "Deleting existing asset $name before reupload."
                Invoke-GitHubApi -Method DELETE -Url "$apiBase/releases/assets/$($existingAsset[0].id)" -OkStatus @(204) | Out-Null
            }
            Upload-GitHubAsset -UploadUrl $release.upload_url -AssetPath $file | Out-Null
        }

        if ($release.draft) {
            Write-ReleaseLog "INFO" "Publishing draft release $Tag."
            Invoke-GitHubApi -Method PATCH -Url "$apiBase/releases/$($release.id)" -Body @{ draft = $false } -OkStatus @(200) | Out-Null
        }
        Update-TesterReadme
        Write-ReleaseLog "OK" "Release published: $ReleasePageUrl"
    } catch {
        if ($createdDraft -and -not $KeepDraftOnFailure -and $release -and $release.id) {
            Write-ReleaseLog "WARN" "Publish failed; deleting created draft release because -KeepDraftOnFailure was not used."
            try {
                Invoke-GitHubApi -Method DELETE -Url "$apiBase/releases/$($release.id)" -OkStatus @(204) | Out-Null
            } catch {
                Write-ReleaseLog "WARN" "Could not delete draft release after failure: $($_.Exception.Message)"
            }
        }
        throw
    }
}

function Verify-ReleaseManifest {
	$tagManifestUrl = "$DownloadBaseUrl/release_manifest.json"
	$latestUrl = "${LatestManifestUrl}?cache_bust=$([System.Uri]::EscapeDataString((Get-Date).ToString("yyyyMMddHHmmss")))"
	if ($DryRun) {
        Write-ReleaseLog "DRY" "Would verify tag manifest URL: $tagManifestUrl"
        Write-ReleaseLog "DRY" "Would verify latest manifest URL: $LatestManifestUrl"
        return
	}
	$curl = Get-CurlExe
	foreach ($manifestUrl in @($tagManifestUrl, $latestUrl)) {
		$parsed = $null
		$lastError = ""
		for ($attempt = 1; $attempt -le 8; $attempt++) {
			Write-ReleaseLog "INFO" "Verifying public manifest URL (attempt $attempt/8): $manifestUrl"
			try {
				$manifest = & $curl --fail --silent --show-error --location --http1.1 --connect-timeout 15 --max-time 60 $manifestUrl
				if ($LASTEXITCODE -ne 0) {
					throw "curl exit code $LASTEXITCODE"
				}
				$parsed = $manifest | ConvertFrom-Json
				break
			} catch {
				$lastError = $_.Exception.Message
				if ($attempt -lt 8) {
					Write-ReleaseLog "WARN" "Public manifest not ready yet: $lastError"
					Start-Sleep -Seconds ([Math]::Min(30, 3 * $attempt))
				}
			}
		}
		if ($null -eq $parsed) {
			throw "Public manifest verification failed for $manifestUrl. Last error: $lastError"
		}
		if ($parsed.latest_version -ne $Version -or [int]$parsed.latest_version_code -ne $VersionCode) {
			throw "Public manifest version mismatch at $manifestUrl. Expected $Version / $VersionCode."
		}
	}
    Write-ReleaseLog "OK" "Public manifest verified."
}

Validate-Inputs
Write-ReleaseLog "INFO" "Release engine starting for $Version ($VersionCode), tag $Tag, step $Step."
if ($DryRun) {
    Write-ReleaseLog "DRY" "Dry-run mode is active; no build, staging mutation, upload, or release mutation will occur."
}

if (Should-RunStep "check") {
    Show-SetupReport
}
if (Should-RunStep "smokes") {
    Invoke-SmokeTests
}
if (Should-RunStep "metadata") {
    Update-ReleaseMetadata
}
if ($Step -eq "build-windows") {
    Update-ReleaseMetadata
    Invoke-BuildWindows
}
if ($Step -eq "prepare-android") {
    Invoke-PrepareAndroid
}
if ($Step -eq "build-android") {
    Update-ReleaseMetadata
    Invoke-BuildAndroid
}
if ($Step -eq "build") {
    Update-ReleaseMetadata
}
if (Should-RunStep "build") {
    Invoke-Builds
}
if ((Should-RunStep "stage") -or $Step -eq "publish") {
    Stage-Artifacts
}
if ((Should-RunStep "notes") -or $Step -eq "publish") {
    Write-ReleaseNotes
}
if ((Should-RunStep "manifest") -or $Step -eq "publish") {
    Write-ManifestAndHashes
}
if (Should-RunStep "publish") {
    Publish-Release
}
if (Should-RunStep "verify") {
    Verify-ReleaseManifest
}

Write-ReleaseLog "OK" "Release engine complete."
