[CmdletBinding()]
param(
    [string] $Model = 'auto',
    [string[]] $Scenario,
    [string] $OutputDirectory,
    [switch] $RecordOnly
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repoRoot = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $PSScriptRoot 'EvalHarness.psm1') -Force

$scenarioPath = Join-Path $repoRoot 'evals\scenarios\routing.json'
$scenarios = @(Get-Content $scenarioPath -Raw | ConvertFrom-Json)
if ($Scenario) {
    $scenarios = @($scenarios | Where-Object id -in $Scenario)
}
if (-not $scenarios.Count) {
    throw 'No matching scenarios.'
}

if (-not $OutputDirectory) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $OutputDirectory = Join-Path $repoRoot "evals\results\$stamp"
}
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null

$instructionDirectory = Join-Path $repoRoot 'instructions'
$previousInstructions = $env:COPILOT_CUSTOM_INSTRUCTIONS_DIRS
$env:COPILOT_CUSTOM_INSTRUCTIONS_DIRS = $instructionDirectory

$failed = 0
try {
    foreach ($item in $scenarios) {
        $outputPath = Join-Path $OutputDirectory "$($item.id).jsonl"
        $arguments = @(
            '-p', [string] $item.prompt,
            '--output-format', 'json',
            '--silent',
            '--no-auto-update',
            '--no-remote',
            '--disable-builtin-mcps',
            '--available-tools=skill',
            '--allow-tool=skill',
            '--model', $Model
        )

        & copilot @arguments *> $outputPath
        if ($LASTEXITCODE -ne 0) {
            throw "Copilot failed for scenario '$($item.id)'."
        }

        $events = @(Read-CopilotEvents -Path $outputPath)
        $result = Test-RouterScenario -Scenario $item -Events $events
        $result |
            ConvertTo-Json -Depth 10 |
            Set-Content (
                Join-Path $OutputDirectory "$($item.id).result.json"
            )

        if ($RecordOnly -or $result.Passed) {
            Write-Output "PASS $($item.id): $($result.Skills -join ', ')"
        }
        else {
            $failed++
            Write-Error (
                "FAIL $($item.id): " + ($result.Errors -join '; ')
            ) -ErrorAction Continue
        }
    }
}
finally {
    $env:COPILOT_CUSTOM_INSTRUCTIONS_DIRS = $previousInstructions
}

if ($failed) {
    exit 1
}
