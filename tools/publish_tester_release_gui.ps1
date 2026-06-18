[CmdletBinding()]
param(
    [switch]$SelfTest,
    [ValidateSet("", "all", "check", "smokes", "build-windows", "prepare-android", "build-android", "publish", "verify")]
    [string]$AutoRunStep = "",
    [switch]$AutoDryRun,
    [switch]$AutoClose
)

if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne "STA") {
    $powershell = (Get-Command powershell.exe -ErrorAction Stop).Source
    Start-Process -FilePath $powershell -ArgumentList @(
        "-NoProfile",
        "-STA",
        "-ExecutionPolicy",
        "Bypass",
        "-File",
        $PSCommandPath
    )
    exit
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = "Stop"
$script:ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$script:EngineScript = Join-Path $PSScriptRoot "publish_tester_release.ps1"
$script:BuildRoot = Join-Path $script:ProjectRoot "build"
$script:SettingsDir = Join-Path $env:APPDATA "SpiritStoneReleasePublisher"
$script:SettingsPath = Join-Path $script:SettingsDir "settings.json"
$script:Utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
$script:ActiveProcess = $null
$script:ActiveJob = $null
$script:StepPollTimer = $null
$script:CurrentStep = $null
$script:LastStepExitCode = 0
$script:ActiveOutputQueue = $null
$script:ActiveErrorQueue = $null
$script:ActiveLogPath = $null
$script:ActiveLogLineCount = 0
$script:ActiveStepStartedAt = $null
$script:AutoStepStarted = $false
$script:AutoStepCompleted = $false
$script:RunAllActive = $false
$script:RunAllSteps = @("check", "smokes", "build-windows", "prepare-android", "build-android", "publish", "verify")
$script:RunAllTotal = 0
$script:RunAllCompleted = 0
$script:PendingRunAllStep = ""
$script:CurrentStepStartPercent = 0
$script:CurrentStepEndPercent = 100
$script:SecretValues = @()
$script:GuiCrashLogPath = Join-Path $script:ProjectRoot ("build\release\logs\gui_log_{0}.log" -f (Get-Date -Format "yyyyMMdd_HHmmss"))
$script:Theme = "Light"
$script:LightBack = [System.Drawing.Color]::FromArgb(240, 240, 240)
$script:LightPanel = [System.Drawing.Color]::FromArgb(250, 250, 250)
$script:LightText = [System.Drawing.Color]::FromArgb(20, 20, 20)
$script:LightInput = [System.Drawing.Color]::White
$script:LightButton = [System.Drawing.SystemColors]::Control
$script:LightBorder = [System.Drawing.Color]::FromArgb(210, 210, 210)
$script:DarkBack = [System.Drawing.Color]::FromArgb(28, 31, 36)
$script:DarkPanel = [System.Drawing.Color]::FromArgb(36, 40, 47)
$script:DarkText = [System.Drawing.Color]::FromArgb(235, 238, 242)
$script:DarkInput = [System.Drawing.Color]::FromArgb(22, 25, 31)
$script:DarkButton = [System.Drawing.Color]::FromArgb(48, 54, 63)
$script:DarkBorder = [System.Drawing.Color]::FromArgb(72, 80, 92)

function Write-GuiCrashLog {
    param([string]$Message)
    try {
        $logDir = Split-Path -Parent $script:GuiCrashLogPath
        if (-not (Test-Path -LiteralPath $logDir)) {
            New-Item -ItemType Directory -Force -Path $logDir | Out-Null
        }
        Add-Content -LiteralPath $script:GuiCrashLogPath -Value ("[{0}] {1}" -f (Get-Date -Format "s"), $Message) -Encoding UTF8
    } catch {
        # Crash logging must not create a second crash.
    }
}

[System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException)
[System.Windows.Forms.Application]::add_ThreadException({
    param($sender, $eventArgs)
    $message = "WinForms thread exception: $($eventArgs.Exception.Message)"
    Write-GuiCrashLog $message
    Append-Log $message ([System.Drawing.Color]::Firebrick)
})
[AppDomain]::CurrentDomain.add_UnhandledException({
    param($sender, $eventArgs)
    $message = "Unhandled GUI exception: $($eventArgs.ExceptionObject)"
    Write-GuiCrashLog $message
})

function Get-JsonFile {
    param([string]$Path)
    if (-not (Test-Path $Path)) {
        return $null
    }
    try {
        return Get-Content -Raw -Path $Path | ConvertFrom-Json
    } catch {
        return $null
    }
}

function Get-GuiSettings {
    if (-not (Test-Path -LiteralPath $script:SettingsPath)) {
        return $null
    }
    try {
        return Get-Content -Raw -LiteralPath $script:SettingsPath | ConvertFrom-Json
    } catch {
        Write-GuiCrashLog "Could not read GUI settings: $($_.Exception.Message)"
        return $null
    }
}

function Get-SettingBool {
    param(
        [object]$Settings,
        [string]$Name,
        [bool]$DefaultValue = $false
    )
    if ($null -eq $Settings -or -not ($Settings.PSObject.Properties.Name -contains $Name)) {
        return $DefaultValue
    }
    try {
        return [bool]$Settings.$Name
    } catch {
        return $DefaultValue
    }
}

function Protect-TokenForCurrentUser {
    param([string]$Token)
    if ([string]::IsNullOrWhiteSpace($Token)) {
        return ""
    }
    return (ConvertTo-SecureString $Token -AsPlainText -Force | ConvertFrom-SecureString)
}

function Unprotect-TokenForCurrentUser {
    param([string]$ProtectedToken)
    if ([string]::IsNullOrWhiteSpace($ProtectedToken)) {
        return ""
    }
    $bstr = [IntPtr]::Zero
    try {
        $secure = ConvertTo-SecureString $ProtectedToken
        $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
        return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    } catch {
        Write-GuiCrashLog "Could not decrypt saved token: $($_.Exception.Message)"
        return ""
    } finally {
        if ($bstr -ne [IntPtr]::Zero) {
            [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
        }
    }
}

function Save-GuiSettings {
    try {
        if (-not (Test-Path -LiteralPath $script:SettingsDir)) {
            New-Item -ItemType Directory -Force -Path $script:SettingsDir | Out-Null
        }
        $protectedToken = ""
        if ($script:RememberTokenBox -and $script:RememberTokenBox.Checked -and $script:TokenBox -and -not [string]::IsNullOrWhiteSpace($script:TokenBox.Text)) {
            $protectedToken = Protect-TokenForCurrentUser $script:TokenBox.Text.Trim()
        }
        $settings = [ordered]@{
            schema = 1
            dry_run = [bool]$script:DryRunBox.Checked
            required_update = [bool]$script:RequiredUpdateBox.Checked
            force_reupload = [bool]$script:ForceReuploadBox.Checked
            keep_draft_on_failure = [bool]$script:KeepDraftBox.Checked
            skip_smokes = [bool]$script:SkipSmokesBox.Checked
            dark_mode = [bool]$script:DarkModeBox.Checked
            remember_token = [bool]$script:RememberTokenBox.Checked
            token_protected = $protectedToken
        }
        $json = $settings | ConvertTo-Json -Depth 4
        [System.IO.File]::WriteAllText($script:SettingsPath, $json + [Environment]::NewLine, $script:Utf8NoBom)
        Write-GuiCrashLog "Saved GUI settings to $script:SettingsPath"
    } catch {
        Write-GuiCrashLog "Could not save GUI settings: $($_.Exception.Message)"
    }
}

function Get-RegexValue {
    param(
        [string]$Path,
        [string]$Pattern
    )
    if (-not (Test-Path $Path)) {
        return ""
    }
    $match = Select-String -Path $Path -Pattern $Pattern -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($match -and $match.Line -match $Pattern) {
        return $Matches[1]
    }
    return ""
}

function Get-DefaultValues {
    $manifest = Get-JsonFile (Join-Path $script:ProjectRoot "release_manifest.example.json")
    $updateConfig = Get-JsonFile (Join-Path $script:ProjectRoot "data\update\update_config.json")
    $exportPresets = Join-Path $script:ProjectRoot "export_presets.cfg"

    $version = ""
    $versionCode = ""
    $tag = ""

    if ($manifest) {
        $version = [string]$manifest.latest_version
        $versionCode = [string]$manifest.latest_version_code
        if ($manifest.release_page_url -match "/tag/([^/]+)$") {
            $tag = $Matches[1]
        }
    }
    if ([string]::IsNullOrWhiteSpace($version)) {
        $version = Get-RegexValue -Path $exportPresets -Pattern 'version/name="([^"]+)"'
    }
    if ([string]::IsNullOrWhiteSpace($versionCode) -and $updateConfig) {
        $versionCode = [string]$updateConfig.current_version_code
    }
    if ([string]::IsNullOrWhiteSpace($tag) -and -not [string]::IsNullOrWhiteSpace($version)) {
        $tag = "v$version"
    }

    return [pscustomobject]@{
        Version = $version
        VersionCode = $versionCode
        Tag = $tag
        ReleaseNotes = ""
        TesterRepo = (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "spirit-stone-tester-builds")
        GitHubRepo = "sogyboi/spirit-stone-tester-builds"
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

function Set-ProcessArgumentList {
    param(
        [System.Diagnostics.ProcessStartInfo]$StartInfo,
        [string[]]$Arguments
    )

    $argumentListProperty = $StartInfo.GetType().GetProperty("ArgumentList")
    if ($argumentListProperty) {
        foreach ($argument in $Arguments) {
            [void]$StartInfo.ArgumentList.Add($argument)
        }
        return
    }

    $StartInfo.Arguments = (($Arguments | ForEach-Object { ConvertTo-CommandLineArgument $_ }) -join " ")
}

function Refresh-SecretRedactionValues {
    $names = @(
        "GITHUB_TOKEN",
        "GH_TOKEN",
        "GITHUB_RELEASE_TOKEN",
        "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD",
        "GODOT_ANDROID_KEYSTORE_PASSWORD",
        "ANDROID_KEYSTORE_PASSWORD"
    )
    $values = New-Object System.Collections.Generic.List[string]
    foreach ($name in $names) {
        foreach ($scope in @("Process", "User", "Machine")) {
            $value = [Environment]::GetEnvironmentVariable($name, $scope)
            if (-not [string]::IsNullOrWhiteSpace($value) -and $value.Length -ge 6) {
                [void]$values.Add($value)
                break
            }
        }
    }
    if ($script:TokenBox -and -not [string]::IsNullOrWhiteSpace($script:TokenBox.Text) -and $script:TokenBox.Text.Length -ge 6) {
        [void]$values.Add($script:TokenBox.Text)
    }
    $script:SecretValues = $values.ToArray()
}

function Redact-LogLine {
    param([string]$Line)
    if ($null -eq $Line) {
        return ""
    }
    $redacted = $Line
    foreach ($secret in $script:SecretValues) {
        $redacted = $redacted.Replace($secret, "[REDACTED]")
    }
    $redacted = $redacted -replace '(?i)(gh[pousr]_|github_pat_)[A-Za-z0-9_]+', '[REDACTED_GITHUB_TOKEN]'
    $redacted = $redacted -replace '(?i)(Bearer\s+)[A-Za-z0-9._\-]+', '$1[REDACTED]'
    return $redacted
}

function Invoke-SafeUiAction {
    param(
        [scriptblock]$Action,
        [string]$Context = "GUI action"
    )
    try {
        & $Action
    } catch {
        $script:LastStepExitCode = 1
        $script:AutoStepCompleted = $true
        $message = "$Context failed: $($_.Exception.Message)"
        Write-GuiCrashLog $message
        if ($script:StatusLabel) {
            $script:StatusLabel.Text = $message
        }
        Append-Log $message ([System.Drawing.Color]::Firebrick)
        [System.Windows.Forms.MessageBox]::Show(
            $message,
            "Tester Release Publisher",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
}

function Get-ThemeColors {
    if ($script:Theme -eq "Dark") {
        return @{
            Back = $script:DarkBack
            Panel = $script:DarkPanel
            Text = $script:DarkText
            Input = $script:DarkInput
            Button = $script:DarkButton
            Border = $script:DarkBorder
            Log = [System.Drawing.Color]::FromArgb(220, 225, 232)
        }
    }
    return @{
        Back = $script:LightBack
        Panel = $script:LightPanel
        Text = $script:LightText
        Input = $script:LightInput
        Button = $script:LightButton
        Border = $script:LightBorder
        Log = [System.Drawing.Color]::Black
    }
}

function Convert-LogColorForTheme {
    param([System.Drawing.Color]$Color)
    if ($script:Theme -ne "Dark") {
        return $Color
    }
    if ($Color.ToArgb() -eq [System.Drawing.Color]::Black.ToArgb()) {
        return (Get-ThemeColors).Log
    }
    if ($Color.ToArgb() -eq [System.Drawing.Color]::Firebrick.ToArgb()) {
        return [System.Drawing.Color]::FromArgb(255, 138, 128)
    }
    if ($Color.ToArgb() -eq [System.Drawing.Color]::DarkGreen.ToArgb()) {
        return [System.Drawing.Color]::FromArgb(145, 220, 140)
    }
    if ($Color.ToArgb() -eq [System.Drawing.Color]::DarkOrange.ToArgb()) {
        return [System.Drawing.Color]::FromArgb(255, 196, 107)
    }
    return $Color
}

function Apply-ThemeToControl {
    param([System.Windows.Forms.Control]$Control)
    if ($null -eq $Control) {
        return
    }
    $colors = Get-ThemeColors
    if ($Control -is [System.Windows.Forms.TextBoxBase]) {
        $Control.BackColor = $colors.Input
        $Control.ForeColor = $colors.Text
        if ($Control -is [System.Windows.Forms.RichTextBox]) {
            $Control.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
        }
    } elseif ($Control -is [System.Windows.Forms.Button]) {
        $Control.BackColor = $colors.Button
        $Control.ForeColor = $colors.Text
        $Control.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
        $Control.FlatAppearance.BorderColor = $colors.Border
    } elseif ($Control -is [System.Windows.Forms.CheckBox]) {
        $Control.BackColor = $colors.Back
        $Control.ForeColor = $colors.Text
    } elseif ($Control -is [System.Windows.Forms.Label]) {
        $Control.BackColor = [System.Drawing.Color]::Transparent
        $Control.ForeColor = $colors.Text
    } else {
        $Control.BackColor = $colors.Back
        $Control.ForeColor = $colors.Text
    }
    foreach ($child in $Control.Controls) {
        Apply-ThemeToControl $child
    }
}

function Apply-Theme {
    $script:Theme = if ($script:DarkModeBox -and $script:DarkModeBox.Checked) { "Dark" } else { "Light" }
    Apply-ThemeToControl $script:Form
    $colors = Get-ThemeColors
    $script:LogBox.BackColor = $colors.Input
    $script:LogBox.ForeColor = $colors.Log
    $script:ProgressBar.BackColor = $colors.Panel
    $script:Form.BackColor = $colors.Back
}

function Append-Log {
    param(
        [string]$Text,
        [System.Drawing.Color]$Color = [System.Drawing.Color]::Black
    )
    if ($null -eq $script:LogBox -or $script:LogBox.IsDisposed -or $script:LogBox.Disposing) {
        return
    }

    $safeText = Redact-LogLine $Text
    $action = {
        try {
            if ($null -eq $script:LogBox -or $script:LogBox.IsDisposed -or $script:LogBox.Disposing) {
                return
            }
            $script:LogBox.SelectionStart = $script:LogBox.TextLength
            $script:LogBox.SelectionLength = 0
            $script:LogBox.SelectionColor = Convert-LogColorForTheme $Color
            $script:LogBox.AppendText("$safeText`r`n")
            $script:LogBox.SelectionColor = $script:LogBox.ForeColor
            $script:LogBox.ScrollToCaret()
        } catch {
            Write-GuiCrashLog "Append-Log failed: $($_.Exception.Message)"
        }
    }
    try {
        if ($script:LogBox.InvokeRequired) {
            [void]$script:LogBox.BeginInvoke([Action]$action)
        } else {
            & $action
        }
    } catch {
        Write-GuiCrashLog "Append-Log dispatch failed: $($_.Exception.Message)"
    }
}

function Set-UiRunning {
    param([bool]$Running)
    if ($script:ProgressBar) {
        $script:ProgressBar.Style = "Blocks"
        $script:ProgressBar.MarqueeAnimationSpeed = 0
    }
    foreach ($button in $script:StepButtons) {
        $button.Enabled = -not $Running
    }
    $script:CheckButton.Enabled = -not $Running
    if ($script:RunAllButton) {
        $script:RunAllButton.Enabled = -not $Running
    }
    $script:OpenBuildButton.Enabled = -not $Running
}

function Set-ProgressValue {
    param(
        [int]$Value,
        [string]$Text = ""
    )
    if (-not $script:ProgressBar) {
        return
    }
    $safeValue = [Math]::Max(0, [Math]::Min(100, $Value))
    $script:ProgressBar.Value = $safeValue
    if ($script:ProgressLabel) {
        if ([string]::IsNullOrWhiteSpace($Text)) {
            $script:ProgressLabel.Text = ("{0}%" -f $safeValue)
        } else {
            $script:ProgressLabel.Text = $Text
        }
    }
}

function Begin-StepProgress {
    param([string]$Step)

    if ($script:RunAllActive -and $script:RunAllTotal -gt 0) {
        $script:CurrentStepStartPercent = [int][Math]::Floor(($script:RunAllCompleted / [double]$script:RunAllTotal) * 100)
        $script:CurrentStepEndPercent = [int][Math]::Floor((($script:RunAllCompleted + 1) / [double]$script:RunAllTotal) * 100)
    } else {
        $script:CurrentStepStartPercent = 0
        $script:CurrentStepEndPercent = 100
    }
    Set-ProgressValue $script:CurrentStepStartPercent ("{0}%" -f $script:CurrentStepStartPercent)
}

function Update-RunningProgress {
    if (-not $script:ProgressBar) {
        return
    }
    $cap = [Math]::Max($script:CurrentStepStartPercent, $script:CurrentStepEndPercent - 1)
    if ($script:ProgressBar.Value -lt $cap) {
        $next = [Math]::Min($cap, $script:ProgressBar.Value + 1)
        Set-ProgressValue $next ("{0}%" -f $next)
    }
}

function Finish-StepProgress {
    param([bool]$Succeeded)
    if ($Succeeded) {
        Set-ProgressValue $script:CurrentStepEndPercent ("{0}%" -f $script:CurrentStepEndPercent)
    }
}

function Get-TokenState {
    if ($script:TokenBox -and -not [string]::IsNullOrWhiteSpace($script:TokenBox.Text)) {
        return "Present (session)"
    }
    $names = @("GITHUB_TOKEN", "GH_TOKEN", "GITHUB_RELEASE_TOKEN")
    foreach ($name in $names) {
        foreach ($scope in @("Process", "User", "Machine")) {
            if (-not [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($name, $scope))) {
                return "Present"
            }
        }
    }
    return "Missing"
}

function Get-DirtyWorktreeState {
    $git = Get-Command git.exe -ErrorAction SilentlyContinue
    if (-not $git) {
        return "Unknown - git.exe not found"
    }
    $status = & $git.Source -C $script:ProjectRoot status --short 2>$null
    if ($LASTEXITCODE -ne 0) {
        return "Unknown - git status failed"
    }
    $count = @($status).Count
    if ($count -eq 0) {
        return "Clean"
    }
    return "Dirty ($count changed paths)"
}

function Get-AndroidSigningState {
    $exportPresets = Join-Path $script:ProjectRoot "export_presets.cfg"
    $releaseKey = Get-RegexValue -Path $exportPresets -Pattern 'keystore/release="([^"]*)"'
    $releaseUser = Get-RegexValue -Path $exportPresets -Pattern 'keystore/release_user="([^"]*)"'
    $releasePassword = Get-RegexValue -Path $exportPresets -Pattern 'keystore/release_password="([^"]*)"'
    $debugKey = Get-RegexValue -Path $exportPresets -Pattern 'keystore/debug="([^"]*)"'

    $envReleaseKey = @(
        "SPIRIT_STONE_ANDROID_KEYSTORE",
        "GODOT_ANDROID_KEYSTORE_RELEASE_PATH",
        "GODOT_ANDROID_KEYSTORE_PATH",
        "ANDROID_KEYSTORE_PATH"
    ) | Where-Object {
        $name = $_
        @("Process", "User", "Machine") | Where-Object {
            -not [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($name, $_))
        } | Select-Object -First 1
    } | Select-Object -First 1
    $envReleaseUser = @(
        "SPIRIT_STONE_ANDROID_KEYSTORE_USER",
        "GODOT_ANDROID_KEYSTORE_RELEASE_USER",
        "GODOT_ANDROID_KEYSTORE_USER",
        "ANDROID_KEYSTORE_USER"
    ) | Where-Object {
        $name = $_
        @("Process", "User", "Machine") | Where-Object {
            -not [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($name, $_))
        } | Select-Object -First 1
    } | Select-Object -First 1
    $envReleasePassword = @(
        "SPIRIT_STONE_ANDROID_KEYSTORE_PASSWORD",
        "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD",
        "GODOT_ANDROID_KEYSTORE_PASSWORD",
        "ANDROID_KEYSTORE_PASSWORD"
    ) | Where-Object {
        $name = $_
        @("Process", "User", "Machine") | Where-Object {
            -not [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($name, $_))
        } | Select-Object -First 1
    } | Select-Object -First 1

    $hasReleaseKey = -not [string]::IsNullOrWhiteSpace($releaseKey) -or $envReleaseKey
    $hasReleaseUser = -not [string]::IsNullOrWhiteSpace($releaseUser) -or $envReleaseUser
    $hasReleasePassword = -not [string]::IsNullOrWhiteSpace($releasePassword) -or $envReleasePassword

    if ($hasReleaseKey -and $hasReleaseUser -and $hasReleasePassword) {
        return "Release signing configured"
    }
    if (-not [string]::IsNullOrWhiteSpace($debugKey) -and (Test-Path $debugKey)) {
        return "Release signing missing; debug keystore present"
    }
    return "Release signing missing"
}

function Update-StatusDisplay {
    $script:TokenLabel.Text = "GitHub token: $(Get-TokenState)"
    $script:DirtyLabel.Text = "Worktree: $(Get-DirtyWorktreeState)"
    $script:SigningLabel.Text = "Android signing: $(Get-AndroidSigningState)"
    $script:EngineLabel.Text = "Engine script: $(if (Test-Path $script:EngineScript) { 'Found' } else { 'Missing' })"
}

function Invoke-SetupCheck {
    Invoke-SafeUiAction {
        Refresh-SecretRedactionValues
        Update-StatusDisplay
        Append-Log "Setup check complete."
        Append-Log $script:TokenLabel.Text
        Append-Log $script:DirtyLabel.Text
        Append-Log $script:SigningLabel.Text
        Append-Log $script:EngineLabel.Text
        if (Test-Path $script:EngineScript) {
            Invoke-ReleaseStep "check"
        }
    } "Setup check"
}

function Add-OptionalArgument {
    param(
        [System.Collections.Generic.List[string]]$Arguments,
        [string]$Name,
        [string]$Value
    )
    if (-not [string]::IsNullOrWhiteSpace($Value)) {
        [void]$Arguments.Add("-$Name")
        [void]$Arguments.Add($Value)
    }
}

function Add-SwitchArgument {
    param(
        [System.Collections.Generic.List[string]]$Arguments,
        [string]$Name,
        [bool]$Enabled
    )
    if ($Enabled) {
        [void]$Arguments.Add("-$Name")
    }
}

function Receive-ReleaseJobOutput {
    param(
        $Job,
        [bool]$AppendToUi = $true
    )

    $received = @(Receive-Job -Job $Job -ErrorAction SilentlyContinue)
    foreach ($item in $received) {
        if ($item -is [pscustomobject] -and ($item.PSObject.Properties.Name -contains "__release_gui_exit_code")) {
            $script:LastStepExitCode = [int]$item.__release_gui_exit_code
        } elseif ($null -ne $item) {
            $line = [string]$item
            if ($AppendToUi -and $script:LogBox -and -not $script:LogBox.IsDisposed) {
                Append-Log $line
            } else {
                Write-GuiCrashLog $line
            }
        }
    }
}

function Complete-ActiveJobForAutoClose {
    if (-not $script:ActiveJob) {
        return
    }

    Receive-ReleaseJobOutput -Job $script:ActiveJob -AppendToUi $false
    $state = $script:ActiveJob.State
    if ($state -eq "Running" -or $state -eq "NotStarted") {
        $script:LastStepExitCode = 2
        Write-GuiCrashLog ("AutoClose would exit while step '{0}' is still {1}; stopping job and reporting launcher failure." -f $script:CurrentStep, $state)
        Stop-Job -Job $script:ActiveJob -ErrorAction SilentlyContinue
        Remove-Job -Job $script:ActiveJob -Force -ErrorAction SilentlyContinue
        $script:ActiveJob = $null
        return
    }

    if ($state -ne "Completed" -and $script:LastStepExitCode -eq 0) {
        $script:LastStepExitCode = 1
    }
    $script:AutoStepCompleted = $true
    Write-GuiCrashLog ("AutoClose finalized step '{0}' from job state {1} with code {2}" -f $script:CurrentStep, $state, $script:LastStepExitCode)
    Remove-Job -Job $script:ActiveJob -Force -ErrorAction SilentlyContinue
    $script:ActiveJob = $null
}

function New-StringQueue {
    return New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
}

function Drain-ProcessOutputQueues {
    param([bool]$AppendToUi = $true)

    foreach ($queueInfo in @(
        @{ Queue = $script:ActiveOutputQueue; Color = [System.Drawing.Color]::Black },
        @{ Queue = $script:ActiveErrorQueue; Color = [System.Drawing.Color]::DarkOrange }
    )) {
        $queue = $queueInfo.Queue
        if (-not $queue) {
            continue
        }
        $line = ""
        while ($queue.TryDequeue([ref]$line)) {
            if ($AppendToUi -and $script:LogBox -and -not $script:LogBox.IsDisposed) {
                Append-Log $line $queueInfo.Color
            } else {
                Write-GuiCrashLog $line
            }
            $line = ""
        }
    }
}

function Poll-ActiveReleaseLog {
    param([bool]$AppendToUi = $true)

    $logDir = Join-Path $script:ProjectRoot "build\release\logs"
    if (-not (Test-Path -LiteralPath $logDir)) {
        return
    }

    if (-not $script:ActiveLogPath -or -not (Test-Path -LiteralPath $script:ActiveLogPath)) {
        $candidate = Get-ChildItem -LiteralPath $logDir -Filter "publish_*.log" -ErrorAction SilentlyContinue |
            Where-Object { -not $script:ActiveStepStartedAt -or $_.LastWriteTime -ge $script:ActiveStepStartedAt.AddSeconds(-2) } |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1
        if ($candidate) {
            $script:ActiveLogPath = $candidate.FullName
            $script:ActiveLogLineCount = 0
        }
    }

    if (-not $script:ActiveLogPath -or -not (Test-Path -LiteralPath $script:ActiveLogPath)) {
        return
    }

    $lines = @(Get-Content -LiteralPath $script:ActiveLogPath -ErrorAction SilentlyContinue)
    if ($lines.Count -le $script:ActiveLogLineCount) {
        return
    }

    for ($index = $script:ActiveLogLineCount; $index -lt $lines.Count; $index++) {
        $line = [string]$lines[$index]
        if ($AppendToUi -and $script:LogBox -and -not $script:LogBox.IsDisposed) {
            Append-Log $line
        } else {
            Write-GuiCrashLog $line
        }
    }
    $script:ActiveLogLineCount = $lines.Count
}

function Complete-ActiveProcessForAutoClose {
    if (-not $script:ActiveProcess) {
        return
    }

    Poll-ActiveReleaseLog -AppendToUi $false
    if (-not $script:ActiveProcess.HasExited) {
        $script:LastStepExitCode = 2
        Write-GuiCrashLog ("AutoClose would exit while step '{0}' is still running; killing process {1} and reporting launcher failure." -f $script:CurrentStep, $script:ActiveProcess.Id)
        try {
            $script:ActiveProcess.Kill()
        } catch {
            Write-GuiCrashLog "Failed to kill active release process during AutoClose: $($_.Exception.Message)"
        }
        $script:ActiveProcess.Dispose()
        $script:ActiveProcess = $null
        return
    }

    $script:LastStepExitCode = [int]$script:ActiveProcess.ExitCode
    $script:AutoStepCompleted = $true
    Poll-ActiveReleaseLog -AppendToUi $false
    Write-GuiCrashLog ("AutoClose finalized step '{0}' from process exit code {1}" -f $script:CurrentStep, $script:LastStepExitCode)
    $script:ActiveProcess.Dispose()
    $script:ActiveProcess = $null
}

function Start-RunAllSteps {
    if ($script:ActiveProcess -and -not $script:ActiveProcess.HasExited) {
        Append-Log "A release step is already running." ([System.Drawing.Color]::DarkOrange)
        return
    }
    Refresh-SecretRedactionValues
    Update-StatusDisplay
    if (-not $script:DryRunBox.Checked -and (Get-TokenState) -eq "Missing") {
        $script:LastStepExitCode = 1
        $script:AutoStepStarted = $true
        $script:AutoStepCompleted = $true
        Set-ProgressValue 0 "0%"
        $script:StatusLabel.Text = "Run All needs a GitHub token."
        Append-Log "Run All includes publishing, so paste a token into the masked GitHub token field or set GH_TOKEN/GITHUB_TOKEN first." ([System.Drawing.Color]::Firebrick)
        return
    }
    $script:RunAllActive = $true
    $script:RunAllCompleted = 0
    $script:RunAllTotal = $script:RunAllSteps.Count
    Set-ProgressValue 0 "0%"
    Append-Log "Run All starting: check, smokes, Windows, Android prep/build, publish, verify."
    Invoke-ReleaseStep $script:RunAllSteps[0]
}

function Continue-RunAllSteps {
    param(
        [string]$FinishedStep,
        [int]$ExitCode
    )

    if (-not $script:RunAllActive) {
        return
    }

    if ($ExitCode -ne 0) {
        $script:RunAllActive = $false
        $script:StatusLabel.Text = "Run All stopped at $FinishedStep."
        Append-Log "Run All stopped at '$FinishedStep' because it failed." ([System.Drawing.Color]::Firebrick)
        return
    }

    $script:RunAllCompleted++
    if ($script:RunAllCompleted -ge $script:RunAllTotal) {
        $script:RunAllActive = $false
        Set-ProgressValue 100 "100%"
        $script:StatusLabel.Text = "Run All complete."
        Append-Log "Run All complete." ([System.Drawing.Color]::DarkGreen)
        return
    }

    $nextStep = $script:RunAllSteps[$script:RunAllCompleted]
    Append-Log "Run All continuing with '$nextStep'."
    $script:PendingRunAllStep = [string]$nextStep
    [void]$script:Form.BeginInvoke([Action]{
        $queuedStep = [string]$script:PendingRunAllStep
        $script:PendingRunAllStep = ""
        Invoke-ReleaseStep $queuedStep
    })
}

function Invoke-ReleaseStep {
    param([string]$Step)

    if ($script:ActiveProcess -and -not $script:ActiveProcess.HasExited) {
        Append-Log "A release step is already running." ([System.Drawing.Color]::DarkOrange)
        return
    }
    if ($script:ActiveJob -and $script:ActiveJob.State -eq "Running") {
        Append-Log "A release step is already running." ([System.Drawing.Color]::DarkOrange)
        return
    }

    Refresh-SecretRedactionValues
    Update-StatusDisplay
    Save-GuiSettings

    if (-not (Test-Path $script:EngineScript)) {
        $script:LastStepExitCode = 1
        $script:StatusLabel.Text = "Cannot run $Step - engine script missing."
        Append-Log "Cannot run step '$Step' because tools\publish_tester_release.ps1 is missing." ([System.Drawing.Color]::Firebrick)
        Append-Log "The GUI wrapper is ready and will call the engine script when it exists." ([System.Drawing.Color]::Firebrick)
        return
    }

    $arguments = New-Object System.Collections.Generic.List[string]
    [void]$arguments.Add("-NoProfile")
    [void]$arguments.Add("-ExecutionPolicy")
    [void]$arguments.Add("Bypass")
    [void]$arguments.Add("-File")
    [void]$arguments.Add($script:EngineScript)
    [void]$arguments.Add("-Step")
    [void]$arguments.Add($Step)
    Add-OptionalArgument -Arguments $arguments -Name "Version" -Value $script:VersionBox.Text.Trim()
    Add-OptionalArgument -Arguments $arguments -Name "VersionCode" -Value $script:VersionCodeBox.Text.Trim()
    Add-OptionalArgument -Arguments $arguments -Name "Tag" -Value $script:TagBox.Text.Trim()
    Add-OptionalArgument -Arguments $arguments -Name "ReleaseNotes" -Value $script:ReleaseNotesBox.Text.Trim()
    Add-OptionalArgument -Arguments $arguments -Name "TesterRepoPath" -Value $script:TesterRepoBox.Text.Trim()
    Add-OptionalArgument -Arguments $arguments -Name "GitHubRepo" -Value $script:GitHubRepoBox.Text.Trim()
    Add-SwitchArgument -Arguments $arguments -Name "DryRun" -Enabled $script:DryRunBox.Checked
    Add-SwitchArgument -Arguments $arguments -Name "RequiredUpdate" -Enabled $script:RequiredUpdateBox.Checked
    Add-SwitchArgument -Arguments $arguments -Name "ForceReupload" -Enabled $script:ForceReuploadBox.Checked
    Add-SwitchArgument -Arguments $arguments -Name "KeepDraftOnFailure" -Enabled $script:KeepDraftBox.Checked
    Add-SwitchArgument -Arguments $arguments -Name "SkipSmokes" -Enabled $script:SkipSmokesBox.Checked

    $script:CurrentStep = $Step
    $script:AutoStepStarted = $true
    $script:AutoStepCompleted = $false
    $script:LastStepExitCode = 0
    $script:ActiveStepStartedAt = Get-Date
    $script:ActiveLogPath = $null
    $script:ActiveLogLineCount = 0
    $powershellExe = (Get-Command powershell.exe -ErrorAction Stop).Source
    $processArgs = $arguments.ToArray()
    Write-GuiCrashLog ("Starting release process: {0} {1}" -f $powershellExe, ($processArgs -join " "))
    Begin-StepProgress $Step

    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $powershellExe
    $startInfo.WorkingDirectory = $script:ProjectRoot
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardOutput = $false
    $startInfo.RedirectStandardError = $false
    $startInfo.CreateNoWindow = $true
    $sessionToken = ""
    if ($script:TokenBox) {
        $sessionToken = $script:TokenBox.Text.Trim()
    }
    if (-not [string]::IsNullOrWhiteSpace($sessionToken)) {
        $startInfo.EnvironmentVariables["GH_TOKEN"] = $sessionToken
        $startInfo.EnvironmentVariables["GITHUB_TOKEN"] = $sessionToken
    }
    Set-ProcessArgumentList -StartInfo $startInfo -Arguments $processArgs

    $script:ActiveProcess = [System.Diagnostics.Process]::new()
    $script:ActiveProcess.StartInfo = $startInfo
    $script:ActiveProcess.EnableRaisingEvents = $true
    if (-not $script:ActiveProcess.Start()) {
        throw "Failed to start release process."
    }

    $script:StepPollTimer = [System.Windows.Forms.Timer]::new()
    $script:StepPollTimer.Interval = 500
    $script:StepPollTimer.Add_Tick({
        try {
            if (-not $script:ActiveProcess) {
                return
            }
            Poll-ActiveReleaseLog -AppendToUi $true
            if (-not $script:ActiveProcess.HasExited) {
                Update-RunningProgress
                return
            }

            $script:StepPollTimer.Stop()
            $stepName = $script:CurrentStep
            Poll-ActiveReleaseLog -AppendToUi $true
            $exitCode = [int]$script:ActiveProcess.ExitCode
            $script:LastStepExitCode = $exitCode
            $script:AutoStepCompleted = $true
            Write-GuiCrashLog ("Process step '{0}' finished with code {1}" -f $stepName, $exitCode)
            $script:ActiveProcess.Dispose()
            $script:ActiveProcess = $null

            Set-UiRunning $false
            Update-StatusDisplay
            if ($exitCode -eq 0) {
                Finish-StepProgress $true
                $script:StatusLabel.Text = "$stepName finished successfully."
                Append-Log "Step '$stepName' finished successfully. Any Godot shutdown warnings above did not fail this step." ([System.Drawing.Color]::DarkGreen)
            } else {
                Finish-StepProgress $false
                $script:StatusLabel.Text = "$stepName failed with exit code $exitCode. The GUI is still running."
                Append-Log "Step '$stepName' failed with exit code $exitCode. Review the log above; the GUI will stay open." ([System.Drawing.Color]::Firebrick)
                Append-Log "Closing this GUI will no longer make the BAT launcher report this as a GUI crash." ([System.Drawing.Color]::DarkOrange)
            }
            Continue-RunAllSteps $stepName $exitCode
        } catch {
            $script:LastStepExitCode = 1
            $script:AutoStepCompleted = $true
            Write-GuiCrashLog "Release process poll failed: $($_.Exception.Message)"
            Append-Log "Release process poll failed: $($_.Exception.Message)" ([System.Drawing.Color]::Firebrick)
            if ($script:StepPollTimer) {
                $script:StepPollTimer.Stop()
            }
            if ($script:ActiveProcess) {
                try {
                    if (-not $script:ActiveProcess.HasExited) {
                        $script:ActiveProcess.Kill()
                    }
                    $script:ActiveProcess.Dispose()
                } catch {
                    Write-GuiCrashLog "Failed to clean active release process after poll error: $($_.Exception.Message)"
                }
                $script:ActiveProcess = $null
            }
            if ($script:ActiveJob) {
                Remove-Job -Job $script:ActiveJob -Force -ErrorAction SilentlyContinue
                $script:ActiveJob = $null
            }
            $script:RunAllActive = $false
            Set-UiRunning $false
        }
    })

    Set-UiRunning $true
    $script:StatusLabel.Text = "Running $Step..."
    Append-Log "Starting step '$Step'."
    Append-Log "The release engine also writes detailed logs under build\\release\\logs."
    $script:StepPollTimer.Start()
}

function Open-BuildFolder {
    if (-not (Test-Path $script:BuildRoot)) {
        New-Item -ItemType Directory -Force -Path $script:BuildRoot | Out-Null
    }
    Start-Process explorer.exe -ArgumentList $script:BuildRoot
}

function New-Label {
    param([string]$Text)
    $label = [System.Windows.Forms.Label]::new()
    $label.Text = $Text
    $label.AutoSize = $true
    $label.Margin = [System.Windows.Forms.Padding]::new(6, 8, 6, 4)
    return $label
}

function New-TextBox {
    param([string]$Text = "")
    $box = [System.Windows.Forms.TextBox]::new()
    $box.Text = $Text
    $box.Anchor = "Left,Right"
    $box.Margin = [System.Windows.Forms.Padding]::new(6, 4, 10, 4)
    $box.Height = 24
    return $box
}

function Add-FieldRow {
    param(
        [System.Windows.Forms.TableLayoutPanel]$Panel,
        [int]$Row,
        [string]$Label,
        [System.Windows.Forms.Control]$Control
    )
    if ($Panel.RowStyles.Count -le $Row) {
        $Panel.RowStyles.Add([System.Windows.Forms.RowStyle]::new([System.Windows.Forms.SizeType]::AutoSize)) | Out-Null
    } else {
        $Panel.RowStyles[$Row] = [System.Windows.Forms.RowStyle]::new([System.Windows.Forms.SizeType]::AutoSize)
    }
    $Panel.Controls.Add((New-Label $Label), 0, $Row)
    $Panel.Controls.Add($Control, 1, $Row)
}

$defaults = Get-DefaultValues
$settings = Get-GuiSettings

$script:Form = [System.Windows.Forms.Form]::new()
$script:Form.Text = "Spirit Stone Tester Release Publisher"
$script:Form.StartPosition = "CenterScreen"
$script:Form.Size = [System.Drawing.Size]::new(1120, 780)
$script:Form.MinimumSize = [System.Drawing.Size]::new(920, 680)

$script:ToolTip = [System.Windows.Forms.ToolTip]::new()
$script:ToolTip.AutoPopDelay = 12000
$script:ToolTip.InitialDelay = 350
$script:ToolTip.ReshowDelay = 100
$script:ToolTip.ShowAlways = $true

function Set-ControlTip {
    param(
        [System.Windows.Forms.Control]$Control,
        [string]$Text
    )
    if ($script:ToolTip -and $Control -and -not [string]::IsNullOrWhiteSpace($Text)) {
        $script:ToolTip.SetToolTip($Control, $Text)
    }
}

$rootPanel = [System.Windows.Forms.TableLayoutPanel]::new()
$rootPanel.Dock = "Fill"
$rootPanel.ColumnCount = 1
$rootPanel.RowCount = 5
$rootPanel.Padding = [System.Windows.Forms.Padding]::new(12)
$rootPanel.RowStyles.Add([System.Windows.Forms.RowStyle]::new([System.Windows.Forms.SizeType]::AutoSize)) | Out-Null
$rootPanel.RowStyles.Add([System.Windows.Forms.RowStyle]::new([System.Windows.Forms.SizeType]::AutoSize)) | Out-Null
$rootPanel.RowStyles.Add([System.Windows.Forms.RowStyle]::new([System.Windows.Forms.SizeType]::AutoSize)) | Out-Null
$rootPanel.RowStyles.Add([System.Windows.Forms.RowStyle]::new([System.Windows.Forms.SizeType]::Percent, 100)) | Out-Null
$rootPanel.RowStyles.Add([System.Windows.Forms.RowStyle]::new([System.Windows.Forms.SizeType]::AutoSize)) | Out-Null
$script:Form.Controls.Add($rootPanel)

$fields = [System.Windows.Forms.TableLayoutPanel]::new()
$fields.Dock = "Top"
$fields.AutoSize = $true
$fields.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
$fields.ColumnCount = 2
$fields.RowCount = 7
$fields.Margin = [System.Windows.Forms.Padding]::new(0, 0, 0, 8)
$fields.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Absolute, 120)) | Out-Null
$fields.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Percent, 100)) | Out-Null
$rootPanel.Controls.Add($fields, 0, 0)

$script:VersionBox = New-TextBox $defaults.Version
$script:VersionCodeBox = New-TextBox $defaults.VersionCode
$script:TagBox = New-TextBox $defaults.Tag
$script:TesterRepoBox = New-TextBox $defaults.TesterRepo
$script:GitHubRepoBox = New-TextBox $defaults.GitHubRepo
$script:TokenBox = New-TextBox ""
$script:TokenBox.UseSystemPasswordChar = $true
if ($settings -and ($settings.PSObject.Properties.Name -contains "token_protected")) {
    $script:TokenBox.Text = Unprotect-TokenForCurrentUser ([string]$settings.token_protected)
}
$script:TokenBox.Add_TextChanged({
    Refresh-SecretRedactionValues
    Update-StatusDisplay
})
$script:ReleaseNotesBox = [System.Windows.Forms.TextBox]::new()
$script:ReleaseNotesBox.Multiline = $true
$script:ReleaseNotesBox.ScrollBars = "Vertical"
$script:ReleaseNotesBox.Height = 96
$script:ReleaseNotesBox.MinimumSize = [System.Drawing.Size]::new(240, 96)
$script:ReleaseNotesBox.Anchor = "Left,Right"
$script:ReleaseNotesBox.Margin = [System.Windows.Forms.Padding]::new(6, 4, 10, 4)

Add-FieldRow $fields 0 "Version" $script:VersionBox
Add-FieldRow $fields 1 "Version code" $script:VersionCodeBox
Add-FieldRow $fields 2 "Tag" $script:TagBox
Add-FieldRow $fields 3 "Release notes" $script:ReleaseNotesBox
Add-FieldRow $fields 4 "Tester repo" $script:TesterRepoBox
Add-FieldRow $fields 5 "GitHub repo" $script:GitHubRepoBox
Add-FieldRow $fields 6 "GitHub token" $script:TokenBox
Set-ControlTip $script:VersionBox "Build version shown in-game and used in release filenames, for example 0.1.6-alpha."
Set-ControlTip $script:VersionCodeBox "Android version code. Increase this number for every APK testers install."
Set-ControlTip $script:TagBox "GitHub release tag. Usually v plus the version, for example v0.1.6-alpha."
Set-ControlTip $script:ReleaseNotesBox "Optional notes for the GitHub release, update manifest, and in-game Notice entry."
Set-ControlTip $script:TesterRepoBox "Local tester-builds repo folder used for release context."
Set-ControlTip $script:GitHubRepoBox "GitHub owner/repo that receives the release assets."
Set-ControlTip $script:TokenBox "Paste a GitHub token here. It is masked, redacted from logs, and only saved encrypted if Remember token is checked."

$statusPanel = [System.Windows.Forms.FlowLayoutPanel]::new()
$statusPanel.Dock = "Top"
$statusPanel.AutoSize = $true
$statusPanel.WrapContents = $true
$statusPanel.Margin = [System.Windows.Forms.Padding]::new(0, 8, 0, 8)
$rootPanel.Controls.Add($statusPanel, 0, 1)

$script:TokenLabel = New-Label "GitHub token: Unknown"
$script:DirtyLabel = New-Label "Worktree: Unknown"
$script:SigningLabel = New-Label "Android signing: Unknown"
$script:EngineLabel = New-Label "Engine script: Unknown"
$statusPanel.Controls.AddRange(@($script:TokenLabel, $script:DirtyLabel, $script:SigningLabel, $script:EngineLabel))

function New-OptionBox {
    param(
        [string]$Text,
        [bool]$Checked = $false
    )
    $box = [System.Windows.Forms.CheckBox]::new()
    $box.Text = $Text
    $box.AutoSize = $true
    $box.Checked = $Checked
    $box.Margin = [System.Windows.Forms.Padding]::new(10, 8, 6, 4)
    return $box
}

$script:DryRunBox = New-OptionBox "Dry run" (Get-SettingBool $settings "dry_run" $false)
$script:RequiredUpdateBox = New-OptionBox "Required update" (Get-SettingBool $settings "required_update" $false)
$script:ForceReuploadBox = New-OptionBox "Force reupload" (Get-SettingBool $settings "force_reupload" $false)
$script:KeepDraftBox = New-OptionBox "Keep draft on failure" (Get-SettingBool $settings "keep_draft_on_failure" $true)
$script:SkipSmokesBox = New-OptionBox "Skip smokes" (Get-SettingBool $settings "skip_smokes" $false)
$script:DarkModeBox = New-OptionBox "Dark mode" (Get-SettingBool $settings "dark_mode" $false)
$script:DarkModeBox.Add_CheckedChanged({ Apply-Theme })
$script:RememberTokenBox = New-OptionBox "Remember token" (Get-SettingBool $settings "remember_token" $true)
Set-ControlTip $script:DryRunBox "Preview the release flow without building, uploading, or changing GitHub releases."
Set-ControlTip $script:RequiredUpdateBox "Marks this build as mandatory in the update manifest. Leave off for normal tester updates."
Set-ControlTip $script:ForceReuploadBox "If a release asset already exists, delete and upload the new copy instead of stopping."
Set-ControlTip $script:KeepDraftBox "If publishing fails after creating a draft release, keep that draft for inspection."
Set-ControlTip $script:SkipSmokesBox "Skip the quick release safety checks. Use only when you already ran them."
Set-ControlTip $script:DarkModeBox "Switch this publisher window between light and dark theme."
Set-ControlTip $script:RememberTokenBox "Save the GitHub token encrypted for your Windows user so the GUI can reload it next time."
$statusPanel.Controls.AddRange(@(
    $script:DryRunBox,
    $script:RequiredUpdateBox,
    $script:ForceReuploadBox,
    $script:KeepDraftBox,
    $script:SkipSmokesBox,
    $script:DarkModeBox,
    $script:RememberTokenBox
))

$buttonPanel = [System.Windows.Forms.FlowLayoutPanel]::new()
$buttonPanel.Dock = "Top"
$buttonPanel.AutoSize = $true
$buttonPanel.WrapContents = $true
$buttonPanel.Margin = [System.Windows.Forms.Padding]::new(0, 2, 0, 8)
$rootPanel.Controls.Add($buttonPanel, 0, 2)

function New-StepButton {
    param(
        [string]$Text,
        [string]$Step,
        [string]$Tip = ""
    )
    $button = [System.Windows.Forms.Button]::new()
    $button.Text = $Text
    $button.Width = 130
    $button.Height = 32
    $button.Margin = [System.Windows.Forms.Padding]::new(4)
    $button.Tag = $Step
    $button.Add_Click({ Invoke-SafeUiAction { Invoke-ReleaseStep ([string]$this.Tag) } "Release step" })
    Set-ControlTip $button $Tip
    return $button
}

$script:CheckButton = [System.Windows.Forms.Button]::new()
$script:CheckButton.Text = "Check Setup"
$script:CheckButton.Width = 130
$script:CheckButton.Height = 32
$script:CheckButton.Margin = [System.Windows.Forms.Padding]::new(4)
$script:CheckButton.Add_Click({ Invoke-SafeUiAction { Invoke-SetupCheck } "Check setup" })
Set-ControlTip $script:CheckButton "Checks Godot, curl, token status, worktree state, Android signing mode, and tester repo path."
$buttonPanel.Controls.Add($script:CheckButton)

$script:RunAllButton = [System.Windows.Forms.Button]::new()
$script:RunAllButton.Text = "Run All"
$script:RunAllButton.Width = 110
$script:RunAllButton.Height = 32
$script:RunAllButton.Margin = [System.Windows.Forms.Padding]::new(4)
$script:RunAllButton.Add_Click({ Invoke-SafeUiAction { Start-RunAllSteps } "Run all" })
Set-ControlTip $script:RunAllButton "Runs the full release flow in order: setup, smokes, Windows, Android, publish, and manifest verify."
$buttonPanel.Controls.Add($script:RunAllButton)

$script:StepButtons = @(
    (New-StepButton "Run Smokes" "smokes" "Runs quick Godot safety tests for Notice, update center, push options, and system integrity."),
    (New-StepButton "Build Windows" "build-windows" "Exports the Windows EXE/PCK and portable ZIP using the Windows Desktop preset."),
    (New-StepButton "Prepare Android" "prepare-android" "Refreshes the custom Android build/template pieces before exporting the APK."),
    (New-StepButton "Build Android" "build-android" "Exports the debug APK and validates it. The watchdog accepts the APK if Godot hangs after export."),
    (New-StepButton "Publish Release" "publish" "Stages assets, writes notes/manifest/hashes, uploads to GitHub, publishes the release, and updates README."),
    (New-StepButton "Verify Manifest" "verify" "Fetches the public release manifest and latest manifest to confirm testers can see this build.")
)
$buttonPanel.Controls.AddRange($script:StepButtons)

$script:OpenBuildButton = [System.Windows.Forms.Button]::new()
$script:OpenBuildButton.Text = "Open Build Folder"
$script:OpenBuildButton.Width = 140
$script:OpenBuildButton.Height = 32
$script:OpenBuildButton.Margin = [System.Windows.Forms.Padding]::new(4)
$script:OpenBuildButton.Add_Click({ Invoke-SafeUiAction { Open-BuildFolder } "Open build folder" })
Set-ControlTip $script:OpenBuildButton "Opens the local build folder where release outputs and logs are written."
$buttonPanel.Controls.Add($script:OpenBuildButton)

$script:LogBox = [System.Windows.Forms.RichTextBox]::new()
$script:LogBox.Dock = "Fill"
$script:LogBox.ReadOnly = $true
$script:LogBox.BackColor = [System.Drawing.Color]::FromArgb(250, 250, 250)
$script:LogBox.Font = [System.Drawing.Font]::new("Consolas", 9)
$rootPanel.Controls.Add($script:LogBox, 0, 3)

$bottomPanel = [System.Windows.Forms.TableLayoutPanel]::new()
$bottomPanel.Dock = "Bottom"
$bottomPanel.ColumnCount = 3
$bottomPanel.RowCount = 1
$bottomPanel.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Percent, 100)) | Out-Null
$bottomPanel.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Absolute, 70)) | Out-Null
$bottomPanel.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Absolute, 260)) | Out-Null
$rootPanel.Controls.Add($bottomPanel, 0, 4)

$script:StatusLabel = [System.Windows.Forms.Label]::new()
$script:StatusLabel.Text = "Ready."
$script:StatusLabel.AutoEllipsis = $true
$script:StatusLabel.Dock = "Fill"
$script:StatusLabel.TextAlign = "MiddleLeft"
$bottomPanel.Controls.Add($script:StatusLabel, 0, 0)

$script:ProgressLabel = [System.Windows.Forms.Label]::new()
$script:ProgressLabel.Text = "0%"
$script:ProgressLabel.AutoEllipsis = $true
$script:ProgressLabel.Dock = "Fill"
$script:ProgressLabel.TextAlign = "MiddleRight"
$bottomPanel.Controls.Add($script:ProgressLabel, 1, 0)

$script:ProgressBar = [System.Windows.Forms.ProgressBar]::new()
$script:ProgressBar.Dock = "Fill"
$script:ProgressBar.Style = "Blocks"
$script:ProgressBar.MarqueeAnimationSpeed = 0
$script:ProgressBar.Minimum = 0
$script:ProgressBar.Maximum = 100
$script:ProgressBar.Value = 0
$bottomPanel.Controls.Add($script:ProgressBar, 2, 0)

$script:Form.Add_FormClosing({
    param($sender, $eventArgs)
    if ($script:ActiveProcess -and -not $script:ActiveProcess.HasExited) {
        $result = [System.Windows.Forms.MessageBox]::Show(
            "A release step is still running. Close anyway?",
            "Release step running",
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        )
        if ($result -ne [System.Windows.Forms.DialogResult]::Yes) {
            $eventArgs.Cancel = $true
            return
        }
        try {
            $script:ActiveProcess.Kill()
        } catch {
            Write-GuiCrashLog "Failed to kill active release process during close: $($_.Exception.Message)"
        }
        $script:ActiveProcess.Dispose()
        $script:ActiveProcess = $null
    }
    if ($script:ActiveJob -and $script:ActiveJob.State -eq "Running") {
        $result = [System.Windows.Forms.MessageBox]::Show(
            "A release step is still running. Close anyway?",
            "Release step running",
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        )
        if ($result -ne [System.Windows.Forms.DialogResult]::Yes) {
            $eventArgs.Cancel = $true
        } else {
            Stop-Job -Job $script:ActiveJob -ErrorAction SilentlyContinue
            Remove-Job -Job $script:ActiveJob -Force -ErrorAction SilentlyContinue
        }
    }
    Save-GuiSettings
})

Refresh-SecretRedactionValues
Update-StatusDisplay
Apply-Theme
Append-Log "GUI ready. Tokens are read from environment or the masked session field and are never printed."
if ($AutoDryRun) {
    $script:DryRunBox.Checked = $true
}
if ($SelfTest) {
    Write-Output ("GUI_SELFTEST_OK fields_height={0} release_notes_bottom={1} status_top={2} dark_toggle={3} run_all={4} progress={5} session_token={6} remember_token={7} tooltips={8}" -f $fields.Height, $script:ReleaseNotesBox.Bottom, $statusPanel.Top, ($null -ne $script:DarkModeBox), ($null -ne $script:RunAllButton), ($null -ne $script:ProgressBar), ($null -ne $script:TokenBox -and $script:TokenBox.UseSystemPasswordChar), ($null -ne $script:RememberTokenBox), ($null -ne $script:ToolTip))
    exit 0
}

if (-not [string]::IsNullOrWhiteSpace($AutoRunStep)) {
    $script:Form.Add_Shown({
        Invoke-SafeUiAction {
            if ($AutoRunStep -eq "all") {
                Start-RunAllSteps
            } else {
                Invoke-ReleaseStep $AutoRunStep
            }
        } "Auto-run step"
    })
    if ($AutoClose) {
        $autoCloseTimer = [System.Windows.Forms.Timer]::new()
        $autoCloseTimer.Interval = 500
        $autoCloseTimer.Add_Tick({
            if (-not $script:AutoStepStarted) {
                return
            }
            if ($script:RunAllActive) {
                return
            }
            if ($script:ActiveProcess -and -not $script:ActiveProcess.HasExited) {
                return
            }
            if ($script:ActiveJob -and $script:ActiveJob.State -eq "Running") {
                return
            }
            if (-not $script:AutoStepCompleted) {
                return
            }
            $autoCloseTimer.Stop()
            $script:Form.Close()
        })
        $autoCloseTimer.Start()
    }
}

try {
    [void]$script:Form.ShowDialog()
} catch {
    $script:LastStepExitCode = 1
    Write-GuiCrashLog "ShowDialog failed: $($_.Exception.Message)"
    Write-Output "Tester release GUI error: $($_.Exception.Message)"
    if (-not $AutoClose) {
        exit 0
    }
}
if ($AutoClose) {
    Complete-ActiveProcessForAutoClose
    Complete-ActiveJobForAutoClose
    if ($script:AutoStepStarted -and -not $script:AutoStepCompleted -and $script:LastStepExitCode -eq 0) {
        $script:LastStepExitCode = 2
        Write-GuiCrashLog "AutoClose exiting before the requested step completed; reporting launcher failure."
    }
    Write-GuiCrashLog ("AutoClose exiting with LastStepExitCode={0}; started={1}; completed={2}; active_process={3}; active_job={4}" -f $script:LastStepExitCode, $script:AutoStepStarted, $script:AutoStepCompleted, ($null -ne $script:ActiveProcess), ($null -ne $script:ActiveJob))
    [Environment]::Exit([int]$script:LastStepExitCode)
}
exit 0
