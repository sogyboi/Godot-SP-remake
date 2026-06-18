param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Args
)

$ErrorActionPreference = "Stop"
$ScriptPath = Join-Path $PSScriptRoot "visual_diff_triage.py"
py -3 $ScriptPath @Args
exit $LASTEXITCODE
