param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Args
)

$ErrorActionPreference = "Stop"
$ScriptPath = Join-Path $PSScriptRoot "bug_bundle.py"
py -3 $ScriptPath @Args
exit $LASTEXITCODE
