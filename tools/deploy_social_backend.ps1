param(
  [switch]$SkipSmoke
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$WorkerDir = Join-Path $RepoRoot "cloudflare/social-worker"
$WorkerUrl = ($env:SOCIAL_WORKER_URL)
if ([string]::IsNullOrWhiteSpace($WorkerUrl)) {
  $WorkerUrl = "https://spirit-stone-social-api.kylepersling.workers.dev"
}
$WorkerUrl = $WorkerUrl.TrimEnd("/")

function Invoke-Step {
  param(
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][scriptblock]$Command
  )
  Write-Host ""
  Write-Host "== $Name =="
  & $Command
}

function Invoke-D1Json {
  param([Parameter(Mandatory = $true)][string]$Sql)
  $raw = & npx wrangler d1 execute spirit-stone-social --remote --json --command $Sql
  if ($LASTEXITCODE -ne 0) {
    throw "wrangler d1 execute failed"
  }
  return (($raw | Out-String) | ConvertFrom-Json)
}

if (!(Test-Path $WorkerDir)) {
  throw "Worker directory not found: $WorkerDir"
}

Push-Location $WorkerDir
try {
  Invoke-Step "Worker dry-run" {
    & npx wrangler deploy --dry-run
    if ($LASTEXITCODE -ne 0) { throw "Worker dry-run failed" }
  }

  Invoke-Step "Apply remote D1 migrations" {
    & npx wrangler d1 migrations apply spirit-stone-social --remote
    if ($LASTEXITCODE -ne 0) { throw "D1 migrations failed" }
  }

  Invoke-Step "Deploy Worker" {
    & npx wrangler deploy
    if ($LASTEXITCODE -ne 0) { throw "Worker deploy failed" }
  }

  if (!$SkipSmoke) {
    Invoke-Step "Live API smoke" {
      & npm run smoke:live
      if ($LASTEXITCODE -ne 0) { throw "Live smoke failed" }
    }

    Invoke-Step "DB safety smoke" {
      & npm run smoke:db
      if ($LASTEXITCODE -ne 0) { throw "DB safety smoke failed" }
    }
  }

  Invoke-Step "Version and DB schema" {
    $version = Invoke-RestMethod -Uri "$WorkerUrl/v1/version" -Method Get
    Write-Host ("Worker: api={0}, snapshot_schema={1}, db_schema={2}, min_client={3}" -f `
      $version.api_version, $version.snapshot_schema_version, $version.db_schema_version, $version.min_client_version_code)

    $tables = Invoke-D1Json "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name"
    $tableNames = @(@($tables)[0].results | ForEach-Object { $_.name })
    Write-Host ("DB tables: {0}" -f ($tableNames -join ", "))

    $maintenance = Invoke-D1Json "SELECT kind, status, started_at, finished_at FROM maintenance_runs ORDER BY started_at DESC LIMIT 1"
    if (@(@($maintenance)[0].results).Count -gt 0) {
      $row = @(@($maintenance)[0].results)[0]
      Write-Host ("Last maintenance: {0} {1} at {2}" -f $row.kind, $row.status, $row.finished_at)
    } else {
      Write-Host "Last maintenance: none recorded yet"
    }
  }
} finally {
  Pop-Location
}
