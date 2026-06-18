param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Args
)

$ErrorActionPreference = "Stop"
$ScriptPath = Join-Path $PSScriptRoot "run_godot_tool.py"
py -3 $ScriptPath @Args
exit $LASTEXITCODE
