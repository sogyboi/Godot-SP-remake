param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Args
)

$ErrorActionPreference = "Stop"
$ScriptPath = Join-Path $PSScriptRoot "provenance_index.py"
py -3 $ScriptPath @Args
exit $LASTEXITCODE
