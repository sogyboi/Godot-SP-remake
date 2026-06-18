param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Args
)

$ErrorActionPreference = "Stop"
$ScriptPath = Join-Path $PSScriptRoot "signet_task_summarizer.py"
py -3 $ScriptPath @Args
exit $LASTEXITCODE
