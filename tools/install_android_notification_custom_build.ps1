param(
	[switch]$RefreshBase
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$overlayRoot = Join-Path $repoRoot "platform\android_notifications_overlay"
$androidRoot = Join-Path $repoRoot "android"
$targetRoot = Join-Path $repoRoot "android\build"
$templatesRoot = Join-Path $env:APPDATA "Godot\export_templates"
$templateZip = Get-ChildItem -Path $templatesRoot -Recurse -Filter "android_source.zip" -ErrorAction SilentlyContinue |
	Sort-Object LastWriteTime -Descending |
	Select-Object -First 1

if (-not $templateZip) {
	throw "Could not find android_source.zip under $templatesRoot"
}

New-Item -ItemType Directory -Path $androidRoot -Force | Out-Null
Set-Content -LiteralPath (Join-Path $androidRoot ".gdignore") -Value ""

if ($RefreshBase -or -not (Test-Path $targetRoot)) {
	$tempRoot = Join-Path $env:TEMP "spirit_stone_android_build_template"
	if (Test-Path $tempRoot) {
		Remove-Item -LiteralPath $tempRoot -Recurse -Force
	}
	New-Item -ItemType Directory -Path $tempRoot | Out-Null
	Expand-Archive -LiteralPath $templateZip.FullName -DestinationPath $tempRoot -Force
	if (Test-Path $targetRoot) {
		Remove-Item -LiteralPath $targetRoot -Recurse -Force
	}
	New-Item -ItemType Directory -Path (Split-Path -Parent $targetRoot) -Force | Out-Null
	Copy-Item -LiteralPath $tempRoot -Destination $targetRoot -Recurse
}

Set-Content -LiteralPath (Join-Path $targetRoot ".gdignore") -Value ""
Copy-Item -Path (Join-Path $overlayRoot "*") -Destination $targetRoot -Recurse -Force
Get-ChildItem -Path (Join-Path $targetRoot "res") -Recurse -Filter "*.import" -ErrorAction SilentlyContinue |
	Remove-Item -Force
$templateVersion = (Get-Content -LiteralPath (Join-Path $templateZip.DirectoryName "version.txt") -Raw).Trim()
Set-Content -LiteralPath (Join-Path $androidRoot ".build_version") -Value $templateVersion
Write-Host "Android custom build prepared at $targetRoot"
