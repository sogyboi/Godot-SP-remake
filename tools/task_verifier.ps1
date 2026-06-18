param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Args
)

$ErrorActionPreference = "Stop"
$ScriptPath = Join-Path $PSScriptRoot "task_verifier.py"
py -3 $ScriptPath @Args
exit $LASTEXITCODE
